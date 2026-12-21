#!/usr/bin/env bash
# Build the debug APK, start the emulator if needed, install and launch the app.
#
# Usage:
#   scripts/deploy_emulator.sh              build, install, launch
#   scripts/deploy_emulator.sh --no-build   install the existing APK
#   scripts/deploy_emulator.sh --fresh      wipe app data before install
set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
cd "$ROOT"
source "$ROOT/scripts/env.sh"

BUILD=1
FRESH=0
for arg in "$@"; do
  case "$arg" in
    --no-build) BUILD=0 ;;
    --fresh) FRESH=1 ;;
    *) echo "Unknown option: $arg" >&2; exit 2 ;;
  esac
done

if [[ $BUILD -eq 1 ]]; then
  echo "==> Building debug APK"
  flutter build apk --debug
fi

if [[ ! -f "$APK_PATH" ]]; then
  echo "APK not found at $APK_PATH. Run scripts/build.sh first." >&2
  exit 1
fi

# Start the emulator in the background if no device is attached.
if ! adb devices | awk 'NR>1 && $2=="device" {found=1} END {exit !found}'; then
  echo "==> No device attached; starting emulator '$AVD_NAME'"
  nohup emulator -avd "$AVD_NAME" -no-audio -no-boot-anim >/tmp/fasting_emulator.log 2>&1 </dev/null &
  disown || true
  echo "==> Waiting for boot"
  adb wait-for-device
  until [[ "$(adb shell getprop sys.boot_completed 2>/dev/null | tr -d '\r')" == "1" ]]; do
    sleep 3
  done
fi

if [[ $FRESH -eq 1 ]]; then
  echo "==> Clearing app data"
  adb shell pm clear "$APP_ID" >/dev/null 2>&1 || true
fi

echo "==> Installing"
adb install -r "$APK_PATH"

echo "==> Launching"
adb shell am start -n "$APP_ID/.MainActivity" >/dev/null
echo "==> Running on emulator"
