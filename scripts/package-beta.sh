#!/bin/zsh
set -euo pipefail

ROOT_DIR="$(cd "$(dirname "$0")/.." && pwd)"
BUILD_ROOT="$ROOT_DIR/build/release"
DERIVED_DATA="$BUILD_ROOT/DerivedData"
APP_PATH="$DERIVED_DATA/Build/Products/Release/Dropline.app"
ZIP_PATH="$BUILD_ROOT/Dropline-beta.zip"

rm -rf "$BUILD_ROOT"
mkdir -p "$BUILD_ROOT"

xcodebuild \
  -project "$ROOT_DIR/HeicAirDropConverter.xcodeproj" \
  -scheme HeicAirDropConverter \
  -configuration Release \
  -derivedDataPath "$DERIVED_DATA" \
  build

ditto -c -k --sequesterRsrc --keepParent "$APP_PATH" "$ZIP_PATH"

echo "Created $ZIP_PATH"
