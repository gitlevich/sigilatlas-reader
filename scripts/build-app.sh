#!/usr/bin/env bash
set -euo pipefail

ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
APP_NAME="Markup"
BUNDLE_ID="${BUNDLE_ID:-com.sigilatlas.reader}"
VERSION="${VERSION:-0.1.0}"
BUILD_NUMBER="${BUILD_NUMBER:-1}"
OUTPUT_DIR="${OUTPUT_DIR:-$ROOT_DIR/build}"
APP_DIR="$OUTPUT_DIR/$APP_NAME.app"

cd "$ROOT_DIR"

BIN_DIR="$(swift build -c release --show-bin-path)"
swift build -c release >&2

rm -rf "$APP_DIR"
mkdir -p "$APP_DIR/Contents/MacOS" "$APP_DIR/Contents/Resources"

cp "$BIN_DIR/$APP_NAME" "$APP_DIR/Contents/MacOS/$APP_NAME"
cp "$ROOT_DIR/Resources/Info.plist" "$APP_DIR/Contents/Info.plist"

plutil -replace CFBundleIdentifier -string "$BUNDLE_ID" "$APP_DIR/Contents/Info.plist"
plutil -replace CFBundleShortVersionString -string "$VERSION" "$APP_DIR/Contents/Info.plist"
plutil -replace CFBundleVersion -string "$BUILD_NUMBER" "$APP_DIR/Contents/Info.plist"

/usr/bin/swift "$ROOT_DIR/scripts/make-icon.swift" "$APP_DIR/Contents/Resources/MarkupIcon.icns"

codesign --force --deep --sign - "$APP_DIR" >/dev/null

echo "$APP_DIR"
