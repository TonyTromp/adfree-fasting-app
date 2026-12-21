#!/usr/bin/env bash
# Build one release APK per CPU architecture, then copy them to dist/ with the
# app version and architecture in their names.
#
# Usage:
#   scripts/build_release.sh               analyse + test + split release APKs
#   scripts/build_release.sh --skip-checks build only (no analyze/test)
set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
cd "$ROOT"
source "$ROOT/scripts/env.sh"

CHECKS=1
for arg in "$@"; do
  case "$arg" in
    --skip-checks) CHECKS=0 ;;
    *) echo "Unknown option: $arg" >&2; exit 2 ;;
  esac
done

# Version comes from pubspec.yaml, e.g. "version: 1.0.0+1" -> 1.0.0 (build 1).
VERSION_LINE="$(grep '^version:' pubspec.yaml)"
VERSION="$(echo "$VERSION_LINE" | sed -E 's/^version:[[:space:]]*([^+[:space:]]+).*/\1/')"
BUILD="$(echo "$VERSION_LINE" | sed -E 's/^[^+]*\+([0-9]+).*/\1/')"

echo "==> Generating code (drift)"
dart run build_runner build --delete-conflicting-outputs

if [[ $CHECKS -eq 1 ]]; then
  echo "==> Analyzing"
  # Infos (e.g. Material deprecation notices) are reported but do not fail the build.
  flutter analyze --no-fatal-infos
  echo "==> Testing"
  flutter test
fi

echo "==> Building release APKs per ABI (version $VERSION, build $BUILD)"
flutter build apk --release --split-per-abi

OUT_DIR="$ROOT/dist"
mkdir -p "$OUT_DIR"
APK_DIR="build/app/outputs/flutter-apk"
COUNT=0
for APK in "$APK_DIR"/app-*-release.apk; do
  [[ -f "$APK" ]] || continue
  ABI="$(basename "$APK" | sed -E 's/^app-(.*)-release\.apk$/\1/')"
  OUT="$OUT_DIR/fasting-${VERSION}+${BUILD}-${ABI}-release.apk"
  cp "$APK" "$OUT"
  echo "    $(basename "$OUT")  ($(du -h "$OUT" | cut -f1))"
  COUNT=$((COUNT + 1))
done

if [[ $COUNT -eq 0 ]]; then
  echo "No release APKs found in $APK_DIR" >&2
  exit 1
fi
echo "==> Done: $COUNT APKs in $OUT_DIR"
