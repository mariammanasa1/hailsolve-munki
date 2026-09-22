#!/bin/zsh
set -u

PUBLIC_REPO_URL="${PUBLIC_REPO_URL:-https://repo.hailsolve.net}"
SCRIPT_DIR="${0:A:h}"
repo=("$HOME"/Library/CloudStorage/MountainDuck-209.188.15.196*SFTP(N[1]))
REPO_ROOT="${MUNKI_REPO_ROOT:-${repo[1]:-}}"
STATE_DIR="${HOME}/Library/Logs/HailSolveMunki"
STATE_FILE="$STATE_DIR/health.state"
LOG_FILE="$STATE_DIR/health.log"
QUIET=0
[[ "${1:-}" == "--quiet" ]] && QUIET=1

/bin/mkdir -p "$STATE_DIR"
tmpdir="$(/usr/bin/mktemp -d /private/tmp/hailsolve-munki-health.XXXXXX)"
trap '/bin/rm -rf "$tmpdir"' EXIT

errors=()
check_plist() {
  local relative="$1"
  local output="$tmpdir/${relative:t}"
  if ! /usr/bin/curl --fail --silent --show-error --location \
      --connect-timeout 10 --max-time 30 "$PUBLIC_REPO_URL/$relative" --output "$output"; then
    errors+=("HTTP failure: $relative")
    return
  fi
  if ! /usr/bin/plutil -lint "$output" >/dev/null 2>&1; then
    errors+=("Invalid plist: $relative")
  fi
}

check_plist "manifests/site_default"
check_plist "manifests/test_user"

if [[ -n "$REPO_ROOT" && -d "$REPO_ROOT/manifests" ]]; then
  catalog_output="$(/usr/bin/python3 "$SCRIPT_DIR/manifest_catalogs.py" "$REPO_ROOT"/manifests/*(N) 2>/dev/null || true)"
  if [[ -n "$catalog_output" ]]; then
    catalog_names=("${(@f)catalog_output}")
    for catalog_name in "${catalog_names[@]}"; do
      check_plist "catalogs/$catalog_name"
    done
  else
    errors+=("Could not determine active catalogs")
  fi
else
  check_plist "catalogs/production"
  check_plist "catalogs/testing"
fi

if ! /usr/bin/curl --fail --silent --show-error --head \
    --connect-timeout 10 --max-time 30 \
    "$PUBLIC_REPO_URL/pkgs/apps/hailsolve/Chrome-153.0.8010.37.dmg" >/dev/null; then
  errors+=("HTTP failure: representative package")
fi

old_state="$(/bin/cat "$STATE_FILE" 2>/dev/null || true)"
timestamp="$(/bin/date -u '+%Y-%m-%dT%H:%M:%SZ')"

if (( ${#errors[@]} )); then
  message="Munki repository unhealthy: ${(j:, :)errors}"
  echo "$timestamp ERROR $message" >> "$LOG_FILE"
  echo "unhealthy" > "$STATE_FILE"
  if [[ "$old_state" != "unhealthy" && "$QUIET" -eq 0 ]]; then
    /usr/bin/osascript -e "display notification \"$message\" with title \"HailSolve Munki\"" >/dev/null 2>&1 || true
  fi
  echo "$message" >&2
  exit 1
fi

echo "$timestamp OK Munki repository healthy" >> "$LOG_FILE"
echo "healthy" > "$STATE_FILE"
if [[ "$old_state" == "unhealthy" && "$QUIET" -eq 0 ]]; then
  /usr/bin/osascript -e 'display notification "Repository access has recovered." with title "HailSolve Munki"' >/dev/null 2>&1 || true
fi
echo "Munki repository healthy."
