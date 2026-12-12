#!/bin/bash
# Rebuilds and reinstalls chi. on an iPhone when its free-team signing is
# about to expire. Meant to run every 15 minutes from a LaunchAgent; it does
# nothing until less than 3 days are left, then waits for the iPhone to be
# reachable (USB or same Wi-Fi) and unlocked.
# Usage: auto-install.sh <devicectl device id>
set -u
DEVICE="$1"
ROOT="$(cd "$(dirname "$0")/.." && pwd)"
WORK="$HOME/Library/Caches/download.homelabx.chi.autoinstall"
STATE="$WORK/expires"
APP="$WORK/dd/Build/Products/Debug-iphoneos/chi.app"
mkdir -p "$WORK"

log() { echo "$(date '+%F %T') $*"; }
notify() { osascript -e "display notification \"$1\" with title \"chi.\""; }
epoch() { date -j -u -f '%Y-%m-%dT%H:%M:%SZ' "$1" +%s; }
expiry() { security cms -D -i "$APP/embedded.mobileprovision" 2>/dev/null | plutil -extract ExpirationDate raw -o - -; }

if [ -f "$STATE" ] && [ $(( $(epoch "$(cat "$STATE")") - $(date +%s) )) -gt 259200 ]; then
  exit 0
fi

lock="$WORK/lock.json"
if ! xcrun devicectl device info lockState --device "$DEVICE" --timeout 30 --json-output "$lock" >/dev/null 2>&1; then
  log "iPhone not reachable"; exit 0
fi
if [ "$(plutil -extract result.passcodeRequired raw -o - "$lock")" != false ]; then
  log "iPhone locked"; exit 0
fi

log "building"
if ! xcodebuild -project "$ROOT/chi.xcodeproj" -scheme chi -configuration Debug \
  -destination "platform=iOS,id=$DEVICE" -derivedDataPath "$WORK/dd" \
  -allowProvisioningUpdates build >"$WORK/build.log" 2>&1; then
  log "build failed"; notify "Tự build thất bại"; exit 1
fi

new="$(expiry)"
if [ -f "$STATE" ] && [ "$new" = "$(cat "$STATE")" ]; then
  log "profile not renewed yet ($new)"; exit 0
fi

if ! xcrun devicectl device install app --device "$DEVICE" "$APP" >"$WORK/install.log" 2>&1; then
  log "install failed"; exit 1
fi
echo "$new" >"$STATE"
log "installed, expires $new"
notify "Đã cài lại, hạn mới $(date -r "$(epoch "$new")" '+%d/%m %H:%M')"
