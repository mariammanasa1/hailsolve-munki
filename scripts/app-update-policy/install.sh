#!/bin/zsh

set -eu

PLIST_BUDDY="/usr/libexec/PlistBuddy"
MANAGED_PREFS="/Library/Managed Preferences"

ensure_plist() {
	local plist="$1"

	/bin/mkdir -p "${plist:h}"
	if [[ ! -e "$plist" ]]; then
		/usr/bin/plutil -create xml1 "$plist"
	elif ! /usr/bin/plutil -lint "$plist" >/dev/null 2>&1; then
		echo "Refusing to overwrite invalid plist: $plist" >&2
		exit 1
	fi
}

ensure_dict() {
	local plist="$1"
	local key_path="$2"

	if ! "$PLIST_BUDDY" -c "Print :$key_path" "$plist" >/dev/null 2>&1; then
		"$PLIST_BUDDY" -c "Add :$key_path dict" "$plist"
	fi
}

set_value() {
	local plist="$1"
	local key_path="$2"
	local value_type="$3"
	local value="$4"

	if ! "$PLIST_BUDDY" -c "Set :$key_path $value" "$plist" >/dev/null 2>&1; then
		"$PLIST_BUDDY" -c "Add :$key_path $value_type $value" "$plist"
	fi
}

slack_plist="$MANAGED_PREFS/com.tinyspeck.slackmacgap.plist"
ensure_plist "$slack_plist"
set_value "$slack_plist" "AutoUpdate" bool false

zoom_plist="$MANAGED_PREFS/us.zoom.config.plist"
ensure_plist "$zoom_plist"
set_value "$zoom_plist" "AU2_EnableAutoUpdate" bool false
set_value "$zoom_plist" "AU2_EnableShowZoomUpdates" bool false
set_value "$zoom_plist" "AU2_EnableUpdateAvailableBanner" bool false
set_value "$zoom_plist" "AU2_EnablePromptUpdateForAU2" bool false
set_value "$zoom_plist" "AU2_EnableUpdateSuccessNotification" bool false
set_value "$zoom_plist" "AU2_EnableManualUpdate" bool false
set_value "$zoom_plist" "AU2_DisableGlobalUpdateButton" bool true
set_value "$zoom_plist" "DisableDiscoverWhatsNew" bool true

chrome_plist="$MANAGED_PREFS/com.google.Keystone.plist"
ensure_plist "$chrome_plist"
ensure_dict "$chrome_plist" "updatePolicies"
ensure_dict "$chrome_plist" "updatePolicies:global"
set_value "$chrome_plist" "updatePolicies:global:UpdateDefault" integer 3

vscode_plist="$MANAGED_PREFS/com.microsoft.VSCode.plist"
if [[ -f "$vscode_plist" ]]; then
	"$PLIST_BUDDY" -c "Delete :UpdateMode" "$vscode_plist" >/dev/null 2>&1 || true
	/usr/sbin/chown root:wheel "$vscode_plist"
	/bin/chmod 644 "$vscode_plist"
	/usr/bin/plutil -lint "$vscode_plist" >/dev/null
fi

for plist in "$slack_plist" "$zoom_plist" "$chrome_plist"; do
	/usr/sbin/chown root:wheel "$plist"
	/bin/chmod 644 "$plist"
	/usr/bin/plutil -lint "$plist" >/dev/null
done

# Flush preference caches. Running applications may still require a restart.
/usr/bin/killall cfprefsd >/dev/null 2>&1 || true

echo "Installed HailSolve app update-notification policies; VS Code update checks are allowed."
exit 0
