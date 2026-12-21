#!/usr/bin/env bash
# Analyse, test and build the debug APK.
#
# Usage:
#   scripts/build.sh              analyse + test + debug APK
#   scripts/build.sh --release    also build a release APK
#   scripts/build.sh --skip-checks  build only (no analyze/test)
set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
cd "$ROOT"
source "$ROOT/scripts/env.sh"

RELEASE=0
CHECKS=1
for arg in "$@"; do
  case "$arg" in
    --release) RELEASE=1 ;;
    --skip-checks) CHECKS=0 ;;
    *) echo "Unknown option: $arg" >&2; exit 2 ;;
  esac
done

echo "==> Generating code (drift)"
dart run build_runner build --delete-conflicting-outputs

if [[ $CHECKS -eq 1 ]]; then
  echo "==> Analyzing"
  # Infos (e.g. Material deprecation notices) are reported but do not fail the build.
  flutter analyze --no-fatal-infos
  echo "==> Testing"
  flutter test
fi

echo "==> Building debug APK"
flutter build apk --debug

if [[ $RELEASE -eq 1 ]]; then
  echo "==> Building release APK"
  flutter build apk --release
fi

echo "==> Done. Debug APK: $ROOT/$APK_PATH"
