#!/usr/bin/env bash
set -euo pipefail

cd "$(dirname "$0")"

if ! command -v xcodebuild >/dev/null 2>&1; then
  echo "xcodebuild is required. Build this on macOS with Xcode installed." >&2
  exit 1
fi

PROJECT="CodexMirror.xcodeproj"
TARGET="CodexMirror"
BUILD_DIR="$PWD/build"
PACKAGE_DIR="$BUILD_DIR/package"
OUT_DIR="$(cd "$PWD/../.." && pwd)"
OUT_IPA="$OUT_DIR/CodexMirror-TrollStore.ipa"

rm -rf "$BUILD_DIR"

xcodebuild \
  -project "$PROJECT" \
  -target "$TARGET" \
  -configuration Release \
  -sdk iphoneos \
  SYMROOT="$BUILD_DIR" \
  CODE_SIGNING_ALLOWED=NO \
  CODE_SIGN_IDENTITY="" \
  DEVELOPMENT_TEAM="" \
  clean build

APP="$BUILD_DIR/Release-iphoneos/CodexMirror.app"
if [[ ! -d "$APP" ]]; then
  echo "Build finished but CodexMirror.app was not found at $APP" >&2
  exit 1
fi

mkdir -p "$PACKAGE_DIR/Payload"
cp -R "$APP" "$PACKAGE_DIR/Payload/"

/usr/bin/codesign --force --deep --sign - --timestamp=none "$PACKAGE_DIR/Payload/CodexMirror.app" || true

if command -v ldid >/dev/null 2>&1; then
  ldid -S "$PACKAGE_DIR/Payload/CodexMirror.app/CodexMirror" || true
fi

(cd "$PACKAGE_DIR" && /usr/bin/zip -qry "$OUT_IPA" Payload)
echo "$OUT_IPA"
