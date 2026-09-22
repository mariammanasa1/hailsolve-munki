# HailSolve Munki Deployment Admin Guide

This repository is a Munki software deployment repo for macOS users. It serves Munki catalogs, manifests, packages, icons, and setup installers from:

```text
https://repo.hailsolve.net
```

Use this guide when enrolling a new Mac, deploying through MDM, validating a user install, or maintaining the package list.

## What Gets Installed

The current production manifest is:

```text
manifests/site_default
```

It uses the `production` catalog and currently installs:

- Google Chrome
- Corporate Wallpaper Update
- Google Earth Pro
- Slack
- Zoom
- OfficePrinters-AllFloors
- Tawk.to-PWA
- Windows-App-PWA

The test manifest is:

```text
manifests/test_user
```

It uses the `testing` catalog and currently installs:

- Corporate Wallpaper Update
- OfficePrinters-AllFloors

## User Enrollment Package

For normal users, deploy these two packages in this order:

1. `munkitools-7.2.0.5741.pkg`
2. `HailSolve-Enroll-Fixed.pkg`

Also deploy this configuration profile through MDM so update notifications appear on screen as alerts instead of only collecting in Notification Center:

```text
setup/ManagedSoftwareCenter-Notifications.mobileconfig
```

Download page:

```text
https://repo.hailsolve.net/setup/
```

Direct package URLs:

```text
https://repo.hailsolve.net/setup/munkitools-7.2.0.5741.pkg
https://repo.hailsolve.net/setup/HailSolve-Enroll-Fixed.pkg
https://repo.hailsolve.net/setup/ManagedSoftwareCenter-Notifications.mobileconfig
```

`HailSolve-Enroll-Fixed.pkg` installs `/Library/Preferences/ManagedInstalls.plist` with:

```text
SoftwareRepoURL = https://repo.hailsolve.net
ClientIdentifier = site_default
```

With those settings, Munki reads:

```text
https://repo.hailsolve.net/manifests/site_default
```

## Manual Deployment

Use this for hands-on setup, remote support sessions, or one-off machines.

1. Download the two setup packages and notification profile from `https://repo.hailsolve.net/setup/`.
2. Install `munkitools-7.2.0.5741.pkg`.
3. Install `HailSolve-Enroll-Fixed.pkg`.
4. Install `ManagedSoftwareCenter-Notifications.mobileconfig`.
5. Open Managed Software Center and allow it to check for updates.
6. Install pending managed software.

Admins can also trigger a check from Terminal:

```bash
sudo /usr/local/munki/managedsoftwareupdate --checkonly
sudo /usr/local/munki/managedsoftwareupdate
```

## MDM Deployment

For MDM deployment, upload or script the two setup packages in this order:

1. Munki tools package: `setup/munkitools-7.2.0.5741.pkg`
2. Enrollment package: `setup/HailSolve-Enroll-Fixed.pkg`

Then deploy the notification profile:

```text
setup/ManagedSoftwareCenter-Notifications.mobileconfig
```

Recommended MDM behavior:

- Install both packages as root.
- Install Munki tools before the enrollment package.
- Install the notification profile at the device/system scope.
- Run a Munki check after enrollment, or let the regular Munki launch daemon perform the first check.
- Target all managed Macs that should receive the `site_default` manifest.

Example post-install verification command:

```bash
/usr/local/munki/managedsoftwareupdate --checkonly
```

## Verify an Enrolled Mac

On a user Mac, confirm the Munki preference file exists:

```bash
sudo defaults read /Library/Preferences/ManagedInstalls
```

Expected key values:

```text
SoftwareRepoURL = "https://repo.hailsolve.net";
ClientIdentifier = "site_default";
```

Confirm Munki can reach the repo:

```bash
sudo /usr/local/munki/managedsoftwareupdate --checkonly
```

Confirm the Managed Software Center notification profile is installed:

```bash
profiles show -type configuration | grep -A3 "Managed Software Center Notification Alerts"
```

Review logs:

```bash
tail -100 /Library/Managed Installs/Logs/ManagedSoftwareUpdate.log
tail -100 /var/log/hailsolve-munki-enroll.log
```

Open the user-facing app:

```bash
open "/Applications/Managed Software Center.app"
```

## Maintain the Repo

Repository layout:

```text
catalogs/       Generated Munki catalogs
icons/          Managed Software Center icons
manifests/      User/site manifests
pkgs/           Installer packages and disk images
pkgsinfo/       Munki package metadata
setup/          Munki tools and enrollment packages
```

When adding or updating software:

1. Add the installer to `pkgs/`, usually under `pkgs/apps/hailsolve/`.
2. Add or update the matching pkginfo file under `pkgsinfo/`.
3. Put the item in the right catalog, normally `production` after testing.
4. Add the pkginfo `name` value to `manifests/site_default` under `managed_installs`.
5. Rebuild catalogs.
6. Test from a Mac with `managedsoftwareupdate --checkonly`.

Typical catalog rebuild command from an admin Mac with Munki tools installed:

```bash
/usr/local/munki/makecatalogs /path/to/munki_repo
```

In this mounted workspace, the repo root is:

```text
/Users/sales/Library/CloudStorage/MountainDuck-209.188.15.196–SFTP
```

## Promote from Testing to Production

Use this workflow for safer app updates:

1. Import or update the package metadata with only the `testing` catalog.
2. Add the item to `manifests/test_user`.
3. Enroll a test Mac with `ClientIdentifier = test_user`, or temporarily set it with:

```bash
sudo defaults write /Library/Preferences/ManagedInstalls ClientIdentifier -string "test_user"
sudo /usr/local/munki/managedsoftwareupdate --checkonly
```

4. Confirm install, launch, and uninstall behavior if applicable.
5. Add `production` to the pkginfo catalog list.
6. Add the item to `manifests/site_default`.
7. Rebuild catalogs.

To return a test Mac to production:

```bash
sudo defaults write /Library/Preferences/ManagedInstalls ClientIdentifier -string "site_default"
sudo /usr/local/munki/managedsoftwareupdate --checkonly
```

## Troubleshooting

If Managed Software Center shows no available items:

- Confirm `SoftwareRepoURL` is `https://repo.hailsolve.net`.
- Confirm `ClientIdentifier` is `site_default`.
- Confirm `https://repo.hailsolve.net/manifests/site_default` is reachable.
- Run `managedsoftwareupdate --checkonly` and review `ManagedSoftwareUpdate.log`.

If apps do not install:

- Confirm the item is in `manifests/site_default`.
- Confirm the pkginfo item is in the `production` catalog.
- Confirm the package path in `installer_item_location` exists under `pkgs/`.
- Rebuild catalogs after any pkginfo or manifest change.

If a user gets the wrong app set:

- Check `ClientIdentifier`.
- `site_default` is the normal production user manifest.
- `test_user` is only for testing.

If enrollment was done with an older package:

- Install `HailSolve-Enroll-Fixed.pkg` again.
- Re-run `managedsoftwareupdate --checkonly`.

## Important Admin Notes

- The repo root file `index.html` is actually a plist manifest, not a normal web page.
- Normal deployment should use `HailSolve-Enroll-Fixed.pkg`, because it points clients to `site_default`.
- Older enrollment packages are still present in `setup/`; avoid using them unless intentionally testing legacy behavior.
- Keep package names in manifests exactly matched to the pkginfo `name` values. For example, `Install Google Earth Pro ` currently includes a trailing space in its name.
