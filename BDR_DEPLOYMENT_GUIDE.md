# BDR Team Deployment Checklist

Use this process to enroll a new macOS user into the HailSolve Munki repo and target the BDR Team manifest.

## What BDR Users Receive

The BDR Team manifest is:

```text
manifests/BDR Team
```

It currently installs:

- Google Chrome
- Corporate Wallpaper Update
- Google Earth Pro
- OfficePrinters-AllFloors
- Slack
- MunkiNotificationPreferences
- Tawk.to-PWA
- Zoom

## Download URLs

Use these files from the setup page:

```text
https://repo.hailsolve.net/setup/munkitools-7.2.0.5741.pkg
https://repo.hailsolve.net/setup/HailSolve-Enroll-Fixed.pkg
https://repo.hailsolve.net/setup/ManagedSoftwareCenter-Notifications.mobileconfig
```

## Manual Deployment Commands

Run these on the new user's Mac from an admin account after downloading the files to `~/Downloads`.

```bash
sudo installer -pkg "$HOME/Downloads/munkitools-7.2.0.5741.pkg" -target /
sudo installer -pkg "$HOME/Downloads/HailSolve-Enroll-Fixed.pkg" -target /
sudo profiles install -type configuration -path "$HOME/Downloads/ManagedSoftwareCenter-Notifications.mobileconfig"
sudo defaults write /Library/Preferences/ManagedInstalls ClientIdentifier -string "BDR Team"
sudo defaults write /Library/Preferences/ManagedInstalls SoftwareRepoURL -string "https://repo.hailsolve.net"
sudo chmod 644 /Library/Preferences/ManagedInstalls.plist
sudo /usr/local/munki/managedsoftwareupdate --checkonly
sudo /usr/local/munki/managedsoftwareupdate
open "/Applications/Managed Software Center.app"
```

## MDM Deployment Process

1. Install `munkitools-7.2.0.5741.pkg`.
2. Install `HailSolve-Enroll-Fixed.pkg`.
3. Install `ManagedSoftwareCenter-Notifications.mobileconfig` at the device/system scope.
4. Set `/Library/Preferences/ManagedInstalls.plist` to:

```text
SoftwareRepoURL = "https://repo.hailsolve.net";
ClientIdentifier = "BDR Team";
```

5. Run a Munki check:

```bash
sudo /usr/local/munki/managedsoftwareupdate --checkonly
```

6. Run the install:

```bash
sudo /usr/local/munki/managedsoftwareupdate
```

## Verification Commands

Confirm the Mac is pointed at the BDR Team manifest:

```bash
sudo defaults read /Library/Preferences/ManagedInstalls SoftwareRepoURL
sudo defaults read /Library/Preferences/ManagedInstalls ClientIdentifier
```

Expected output:

```text
https://repo.hailsolve.net
BDR Team
```

Confirm Munki can read the BDR manifest and find software:

```bash
sudo /usr/local/munki/managedsoftwareupdate --checkonly
tail -100 "/Library/Managed Installs/Logs/ManagedSoftwareUpdate.log"
```

Confirm the notification profile is installed:

```bash
profiles show -type configuration | grep -A3 "Managed Software Center Notification Alerts"
```

Open the user-facing app:

```bash
open "/Applications/Managed Software Center.app"
```

## Troubleshooting

If the user receives the wrong software list, re-check:

```bash
sudo defaults read /Library/Preferences/ManagedInstalls ClientIdentifier
```

It must be exactly:

```text
BDR Team
```

If Managed Software Center is empty, run:

```bash
sudo /usr/local/munki/managedsoftwareupdate --checkonly
tail -100 "/Library/Managed Installs/Logs/ManagedSoftwareUpdate.log"
```

If notification popups do not appear, confirm the profile is installed and notifications are enabled for Managed Software Center.

## Update Schedule Note

The admin AutoPkg/Munki repo automation is scheduled for 10:00 AM Central time in:

```text
automation/autopkg/com.hailsolve.autopkg-munki.plist
```
