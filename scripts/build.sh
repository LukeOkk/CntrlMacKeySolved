#!/usr/bin/env bash
set -euo pipefail

# Build a universal .app bundle (arm64 + x86_64) using SwiftPM.
# Output: build/CntrlMacKeySolved.app

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
cd "$ROOT"

APP_NAME="CntrlMacKeySolved"
DISPLAY_NAME="CntrlMacKeySolved"
BUILD_DIR="$ROOT/build"
APP_BUNDLE="$BUILD_DIR/$APP_NAME.app"
CONTENTS="$APP_BUNDLE/Contents"
MACOS_DIR="$CONTENTS/MacOS"
RES_DIR="$CONTENTS/Resources"

echo "==> Limpiando $BUILD_DIR"
rm -rf "$BUILD_DIR"
mkdir -p "$MACOS_DIR" "$RES_DIR"

ARM64_TRIPLE="arm64-apple-macosx11.0"
X86_64_TRIPLE="x86_64-apple-macosx11.0"

echo "==> Build arm64"
swift build -c release --triple "$ARM64_TRIPLE"
ARM64_BIN="$(swift build -c release --triple "$ARM64_TRIPLE" --show-bin-path)/$APP_NAME"

echo "==> Build x86_64"
if swift build -c release --triple "$X86_64_TRIPLE"; then
    X86_64_BIN="$(swift build -c release --triple "$X86_64_TRIPLE" --show-bin-path)/$APP_NAME"
    UNIVERSAL=1
else
    echo "    (x86_64 falló, generando binario solo arm64)"
    UNIVERSAL=0
    X86_64_BIN=""
fi

if [ "$UNIVERSAL" = "1" ] && [ -f "$X86_64_BIN" ]; then
    echo "==> lipo universal"
    lipo -create "$ARM64_BIN" "$X86_64_BIN" -output "$MACOS_DIR/$APP_NAME"
else
    cp "$ARM64_BIN" "$MACOS_DIR/$APP_NAME"
fi

chmod +x "$MACOS_DIR/$APP_NAME"

echo "==> Info.plist"
cp "$ROOT/Resources/Info.plist" "$CONTENTS/Info.plist"

echo "==> Firma ad-hoc"
codesign --force --deep --sign - "$APP_BUNDLE"

echo "==> Listo: $APP_BUNDLE"
file "$MACOS_DIR/$APP_NAME"
