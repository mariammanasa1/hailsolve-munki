#!/bin/zsh

PLIST_BUDDY="/usr/libexec/PlistBuddy"
MANAGED_PREFS="/Library/Managed Preferences"

expect_value() {
	local plist="$1"
	local key_path="$2"
	local expected="$3"
	local actual

	[[ -f "$plist" ]] || return 1
	/usr/bin/plutil -lint "$plist" >/dev/null 2>&1 || return 1
	actual=$("$PLIST_BUDDY" -c "Print :$key_path" "$plist" 2>/dev/null) || return 1
	[[ "$actual" == "$expected" ]]
}

slack_plist="$MANAGED_PREFS/com.tinyspeck.slackmacgap.plist"
zoom_plist="$MANAGED_PREFS/us.zoom.config.plist"
chrome_plist="$MANAGED_PREFS/com.google.Keystone.plist"
vscode_plist="$MANAGED_PREFS/com.microsoft.VSCode.plist"

expect_value "$slack_plist" "AutoUpdate" false || exit 0

expect_value "$zoom_plist" "AU2_EnableAutoUpdate" false || exit 0
expect_value "$zoom_plist" "AU2_EnableShowZoomUpdates" false || exit 0
expect_value "$zoom_plist" "AU2_EnableUpdateAvailableBanner" false || exit 0
expect_value "$zoom_plist" "AU2_EnablePromptUpdateForAU2" false || exit 0
expect_value "$zoom_plist" "AU2_EnableUpdateSuccessNotification" false || exit 0
expect_value "$zoom_plist" "AU2_EnableManualUpdate" false || exit 0
expect_value "$zoom_plist" "AU2_DisableGlobalUpdateButton" true || exit 0
expect_value "$zoom_plist" "DisableDiscoverWhatsNew" true || exit 0

expect_value "$chrome_plist" "updatePolicies:global:UpdateDefault" 3 || exit 0

# VS Code is intentionally excluded from the disable policy. Re-run the
# policy if the legacy managed UpdateMode key is still present so it is removed.
if [[ -f "$vscode_plist" ]] && \
   "$PLIST_BUDDY" -c "Print :UpdateMode" "$vscode_plist" >/dev/null 2>&1; then
	exit 0
fi

# Munki installcheck convention: 0 means install is needed; 1 means installed.
exit 1
