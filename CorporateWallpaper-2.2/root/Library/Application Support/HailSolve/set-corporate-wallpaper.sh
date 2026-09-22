#!/bin/bash

TARGET_WALLPAPER="/Users/Shared/Wallpapers/LogoWallpaper1.jpg"

log() {
  /usr/bin/logger -t hailsolve-wallpaper -- "$1"
}

if [ ! -r "$TARGET_WALLPAPER" ]; then
  log "Wallpaper image is missing or unreadable: $TARGET_WALLPAPER"
  exit 1
fi

# A LaunchAgent runs in the signed-in user's Aqua session. Retrying lets Dock
# and System Events finish starting after login before the desktop is changed.
for attempt in 1 2 3 4 5 6; do
  if /usr/bin/osascript - "$TARGET_WALLPAPER" <<'OSA'
on run argv
  set wallpaperPath to item 1 of argv
  tell application "System Events"
    repeat with desktopItem in desktops
      set picture of desktopItem to wallpaperPath
    end repeat
  end tell
end run
OSA
  then
    log "Applied corporate wallpaper."
    exit 0
  fi

  /bin/sleep 5
done

log "Unable to apply corporate wallpaper after login."
exit 1
