# AutoPkg Munki Automation

This folder automates vendor app imports into this Munki repo.

Managed by AutoPkg:

- Slack
- Google Chrome
- Zoom
- Google Earth Pro
- Microsoft Teams (new Teams)

Left manual/custom:

- HailSolve PWAs
- Wallpaper packages
- Printer packages
- Enrollment/setup packages

## First-Time Setup

AutoPkg 2.9.0 is installed on this admin Mac. The installer is also cached here for reinstall/recovery:

```sh
/private/tmp/autopkg-2.9.0.pkg
```

Reinstall it with admin rights if needed:

```sh
sudo installer -pkg /private/tmp/autopkg-2.9.0.pkg -target /
```

Run the automation manually with:

```sh
./automation/autopkg/run-autopkg-munki.sh
```

## Schedule

Run the script daily or weekly from this repo path. It updates AutoPkg recipe repos, runs the recipes in `recipes.txt`, and rebuilds Munki catalogs.

Logs are written to:

```sh
automation/autopkg/logs/
```

Before publication, the automation now builds catalogs in local temporary
storage and validates all manifests, catalog entries, installer paths, and
icons. It uploads versioned production/testing catalogs, verifies those exact
URLs, and only then switches manifests to the new catalog generation. Recipe
trust verification is mandatory; a failed recipe, validation, or health check
stops publication.

Repository health is checked every 30 minutes by
`com.hailsolve.munki-repo-health`. It sends a local notification only when the
state changes to unhealthy or recovers.

The retention helper intentionally targets only the five AutoPkg-managed app
families and never deletes unrelated/orphaned custom packages. It keeps three
versions of each catalog/OS variant and requires a recoverable local archive
when applying changes:

```sh
./automation/autopkg/prune_managed_apps.py . --keep 3
./automation/autopkg/prune_managed_apps.py . --keep 3 --apply \
  --archive /private/tmp/hailsolve-munki-retention-YYYYMMDD
```

A launchd plist is included for a daily 10:00 AM run:

```sh
automation/autopkg/com.hailsolve.autopkg-munki.plist
```

Because launchd has trouble opening scripts directly from the MountainDuck
repo path, install the local wrapper first:

```sh
mkdir -p ~/Library/Scripts
cp automation/autopkg/hailsolve-autopkg-munki-launchd.zsh ~/Library/Scripts/hailsolve-autopkg-munki.zsh
cp automation/autopkg/healthcheck.sh ~/Library/Scripts/hailsolve-munki-repo-health.zsh
cp automation/autopkg/manifest_catalogs.py ~/Library/Scripts/manifest_catalogs.py
mkdir -p ~/Library/Scripts/hailsolve-autopkg-overrides
cp automation/autopkg/overrides/*.recipe ~/Library/Scripts/hailsolve-autopkg-overrides/
chmod 755 ~/Library/Scripts/hailsolve-autopkg-munki.zsh
```

The LaunchAgent is installed for the `sales` admin user at:

```sh
~/Library/LaunchAgents/com.hailsolve.autopkg-munki.plist
```

Reload it with:

```sh
mkdir -p ~/Library/LaunchAgents
mkdir -p ~/Library/Scripts
cp automation/autopkg/hailsolve-autopkg-munki-launchd.zsh ~/Library/Scripts/hailsolve-autopkg-munki.zsh
mkdir -p ~/Library/Scripts/hailsolve-autopkg-overrides
cp automation/autopkg/overrides/*.recipe ~/Library/Scripts/hailsolve-autopkg-overrides/
chmod 755 ~/Library/Scripts/hailsolve-autopkg-munki.zsh
chmod 755 ~/Library/Scripts/hailsolve-munki-repo-health.zsh ~/Library/Scripts/manifest_catalogs.py
cp automation/autopkg/com.hailsolve.autopkg-munki.plist ~/Library/LaunchAgents/
cp automation/autopkg/com.hailsolve.munki-repo-health.plist ~/Library/LaunchAgents/
launchctl bootstrap "gui/$(id -u)" ~/Library/LaunchAgents/com.hailsolve.autopkg-munki.plist
launchctl bootstrap "gui/$(id -u)" ~/Library/LaunchAgents/com.hailsolve.munki-repo-health.plist
launchctl enable "gui/$(id -u)/com.hailsolve.autopkg-munki"
```
