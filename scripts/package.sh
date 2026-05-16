#!/usr/bin/env bash
set -euo pipefail

# Package the built .app as a distributable .dmg.
# Requires scripts/build.sh to have been run first.

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
cd "$ROOT"

APP_NAME="CntrlMacKeySolved"
DISPLAY_NAME="CntrlMacKeySolved"
BUILD_DIR="$ROOT/build"
APP_BUNDLE="$BUILD_DIR/$APP_NAME.app"
DMG_PATH="$BUILD_DIR/$APP_NAME.dmg"
STAGING="$BUILD_DIR/dmg-staging"

if [ ! -d "$APP_BUNDLE" ]; then
    echo "ERROR: $APP_BUNDLE no existe. Ejecuta scripts/build.sh primero." >&2
    exit 1
fi

echo "==> Preparando staging"
rm -rf "$STAGING" "$DMG_PATH"
mkdir -p "$STAGING"
cp -R "$APP_BUNDLE" "$STAGING/$DISPLAY_NAME.app"
ln -s /Applications "$STAGING/Applications"

echo "==> Creando .dmg"
hdiutil create \
    -volname "$DISPLAY_NAME" \
    -srcfolder "$STAGING" \
    -ov \
    -format UDZO \
    "$DMG_PATH"

rm -rf "$STAGING"

echo "==> Listo: $DMG_PATH"
ls -lh "$DMG_PATH"
