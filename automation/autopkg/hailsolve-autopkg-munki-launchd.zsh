#!/bin/zsh
set -euo pipefail

export PATH="/usr/local/bin:/usr/local/munki:/usr/bin:/bin:/usr/sbin:/sbin"
export FAIL_RECIPES_WITHOUT_TRUST_INFO=1

repo=("$HOME"/Library/CloudStorage/MountainDuck-209.188.15.196*SFTP(N[1]))
if [[ -z "$repo" ]]; then
  echo "Munki repo mount was not found under ~/Library/CloudStorage." >&2
  exit 66
fi

REPO_ROOT="$repo"
SCRIPT_DIR="${REPO_ROOT}/automation/autopkg"
LOCAL_RECIPE_DIR="$HOME/Library/Scripts/hailsolve-autopkg-overrides"
LOG_DIR="${SCRIPT_DIR}/logs"
LOG_FILE="${LOG_DIR}/autopkg-$(date +%Y%m%d-%H%M%S).log"
AUTOPKG="/usr/local/bin/autopkg"
LOCK_DIR="/private/tmp/com.hailsolve.autopkg-munki.lock"

if ! /bin/mkdir "$LOCK_DIR" 2>/dev/null; then
  echo "Another HailSolve AutoPkg run is already active; exiting." >&2
  exit 75
fi
trap '/bin/rmdir "$LOCK_DIR" 2>/dev/null || true' EXIT

recipes=(
  "Slack.hailsolve.munki.recipe"
  "Chrome.hailsolve.munki.recipe"
  "Zoom.hailsolve.munki.recipe"
  "GoogleEarthPro.hailsolve.munki.recipe"
  "MicrosoftTeams.hailsolve.munki.recipe"
)

mkdir -p "$LOG_DIR"

if [[ ! -x "$AUTOPKG" ]]; then
  echo "AutoPkg is not installed. Install /private/tmp/autopkg-2.9.0.pkg as root, then rerun this script." | tee -a "$LOG_FILE"
  exit 1
fi

if [[ ! -x /usr/local/munki/makecatalogs ]]; then
  echo "Munki makecatalogs was not found at /usr/local/munki/makecatalogs." | tee -a "$LOG_FILE"
  exit 1
fi

if [[ ! -d "$LOCAL_RECIPE_DIR" ]]; then
  echo "Missing local recipe directory: $LOCAL_RECIPE_DIR" | tee -a "$LOG_FILE"
  exit 1
fi

echo "Munki repo: $REPO_ROOT" | tee -a "$LOG_FILE"

echo "Adding/updating common recipe repositories..." | tee -a "$LOG_FILE"
"$AUTOPKG" repo-add recipes 2>&1 | tee -a "$LOG_FILE"
"$AUTOPKG" repo-add homebysix-recipes 2>&1 | tee -a "$LOG_FILE"
"$AUTOPKG" repo-add kevinmcox-recipes 2>&1 | tee -a "$LOG_FILE"
"$AUTOPKG" repo-add dataJAR-recipes 2>&1 | tee -a "$LOG_FILE"
"$AUTOPKG" repo-add hansen-m-recipes 2>&1 | tee -a "$LOG_FILE"
"$AUTOPKG" repo-update all 2>&1 | tee -a "$LOG_FILE"

echo "Running local recipe overrides from $LOCAL_RECIPE_DIR..." | tee -a "$LOG_FILE"
for recipe in "${recipes[@]}"; do
  recipe_ref="$LOCAL_RECIPE_DIR/$recipe"
  if [[ ! -f "$recipe_ref" ]]; then
    echo "Missing local recipe override: $recipe_ref" | tee -a "$LOG_FILE"
    exit 1
  fi
  echo "==> $recipe_ref" | tee -a "$LOG_FILE"
  recipe_identifier="$(/usr/bin/plutil -extract Identifier raw -o - "$recipe_ref")"
  "$AUTOPKG" verify-trust-info --override-dir "${recipe_ref:h}" "$recipe_identifier" 2>&1 | tee -a "$LOG_FILE"
  "$AUTOPKG" run -k MUNKI_REPO="$REPO_ROOT" "$recipe_ref" 2>&1 | tee -a "$LOG_FILE"
done

echo "Validating and publishing Munki catalogs..." | tee -a "$LOG_FILE"
"$SCRIPT_DIR/validate-and-publish.sh" "$REPO_ROOT" 2>&1 | tee -a "$LOG_FILE"

echo "Done. Log: $LOG_FILE" | tee -a "$LOG_FILE"
