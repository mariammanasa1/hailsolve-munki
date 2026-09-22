#!/bin/zsh
set -euo pipefail

export PATH="/usr/local/munki:/usr/local/bin:/usr/bin:/bin:/usr/sbin:/sbin"

SCRIPT_DIR="${0:A:h}"
REPO_ROOT="${1:-${SCRIPT_DIR:h:h}}"
PUBLIC_REPO_URL="${PUBLIC_REPO_URL:-https://repo.hailsolve.net}"
STAGING="$(/usr/bin/mktemp -d /private/tmp/hailsolve-munki-publish.XXXXXX)"
RELEASE_ID="$(/bin/date -u '+%Y%m%d%H%M%S')"

cleanup() {
  /bin/rm -rf "$STAGING"
}
trap cleanup EXIT

/bin/mkdir -p "$STAGING/catalogs" "$STAGING/icons" "$STAGING/manifests" "$STAGING/pkgsinfo"
/usr/bin/rsync -a --exclude='.DS_Store' "$REPO_ROOT/pkgsinfo/" "$STAGING/pkgsinfo/"
/usr/bin/rsync -a --exclude='.DS_Store' "$REPO_ROOT/icons/" "$STAGING/icons/"
/usr/bin/rsync -a --exclude='.DS_Store' "$REPO_ROOT/manifests/" "$STAGING/manifests/"
/bin/ln -s "$REPO_ROOT/pkgs" "$STAGING/pkgs"

echo "Building catalogs in local staging: $STAGING"
/usr/local/munki/makecatalogs "$STAGING"
/usr/bin/python3 "$SCRIPT_DIR/validate_repo.py" "$STAGING" "$REPO_ROOT"

production_name="production-$RELEASE_ID"
testing_name="testing-$RELEASE_ID"

for logical_name in production testing; do
  versioned_name="${logical_name}-$RELEASE_ID"
  /bin/cp "$STAGING/catalogs/$logical_name" "$REPO_ROOT/catalogs/$versioned_name"
  /bin/chmod 644 "$REPO_ROOT/catalogs/$versioned_name"
done

if [[ -f "$STAGING/icons/_icon_hashes.plist" ]]; then
  /bin/cp "$STAGING/icons/_icon_hashes.plist" "$REPO_ROOT/icons/._icon_hashes.plist.new"
  /bin/chmod 644 "$REPO_ROOT/icons/._icon_hashes.plist.new"
  /bin/mv -f "$REPO_ROOT/icons/._icon_hashes.plist.new" "$REPO_ROOT/icons/_icon_hashes.plist"
fi

echo "Versioned catalogs uploaded. Verifying them before switching manifests..."
for attempt in {1..60}; do
  production_ok=0
  testing_ok=0
  production_tmp="$STAGING/remote-production"
  testing_tmp="$STAGING/remote-testing"
  /usr/bin/curl --fail --silent --show-error --location --connect-timeout 10 --max-time 30 \
    "$PUBLIC_REPO_URL/catalogs/$production_name" --output "$production_tmp" && \
    /usr/bin/plutil -lint "$production_tmp" >/dev/null 2>&1 && production_ok=1
  /usr/bin/curl --fail --silent --show-error --location --connect-timeout 10 --max-time 30 \
    "$PUBLIC_REPO_URL/catalogs/$testing_name" --output "$testing_tmp" && \
    /usr/bin/plutil -lint "$testing_tmp" >/dev/null 2>&1 && testing_ok=1
  if [[ "$production_ok" -eq 1 && "$testing_ok" -eq 1 ]]; then
    echo "Versioned catalogs passed public HTTP and plist checks on attempt $attempt."
    /usr/bin/python3 "$SCRIPT_DIR/switch_manifest_catalogs.py" "$REPO_ROOT/manifests" \
      --production "$production_name" --testing "$testing_name"
    for manifest in "$REPO_ROOT"/manifests/*(N); do
      /usr/bin/plutil -lint "$manifest"
    done
    echo "Waiting for switched manifests to become publicly healthy..."
    for manifest_attempt in {1..60}; do
      if "$SCRIPT_DIR/healthcheck.sh" --quiet; then
        echo "Blue/green publication completed on manifest check $manifest_attempt."
        exit 0
      fi
      /bin/sleep 5
    done
    echo "ERROR: Switched manifests did not become healthy within five minutes." >&2
    exit 1
  fi
  /bin/sleep 5
done

echo "ERROR: Versioned catalogs did not become publicly readable within five minutes; manifests were not switched." >&2
exit 1
