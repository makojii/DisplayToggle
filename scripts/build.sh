#!/bin/bash
# build/DisplayToggle.app を組み立てる（Xcode なしで動くよう swiftc を直接使う）
set -euo pipefail
cd "$(dirname "$0")/.."

APP=build/DisplayToggle.app
rm -rf "$APP"
mkdir -p "$APP/Contents/MacOS"

swiftc -O -o "$APP/Contents/MacOS/DisplayToggle" Sources/Core/*.swift Sources/App/*.swift
cp Resources/Info.plist "$APP/Contents/Info.plist"
codesign --force --sign - "$APP"

echo "built: $APP"
