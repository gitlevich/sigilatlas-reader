#!/usr/bin/env bash
set -euo pipefail

ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
INSTALL_DIR="${INSTALL_DIR:-$HOME/Applications}"
APP_NAME="Markup.app"

APP_PATH="$("$ROOT_DIR/scripts/build-app.sh")"
DESTINATION="$INSTALL_DIR/$APP_NAME"

mkdir -p "$INSTALL_DIR"
rm -rf "$DESTINATION"
ditto "$APP_PATH" "$DESTINATION"

LSREGISTER="/System/Library/Frameworks/CoreServices.framework/Frameworks/LaunchServices.framework/Support/lsregister"
"$LSREGISTER" -f "$DESTINATION"

/usr/bin/swift "$ROOT_DIR/scripts/set-default-handler.swift" "$DESTINATION"

echo "$DESTINATION"
