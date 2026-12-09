#!/usr/bin/env bash
# Builds build/Nocturne.app from the Swift package (no Xcode project needed).
set -euo pipefail

cd "$(dirname "$0")/.."
swift build -c release

app="build/Nocturne.app"
rm -rf "$app"
mkdir -p "$app/Contents/MacOS"
cp "$(swift build -c release --show-bin-path)/Nocturne" "$app/Contents/MacOS/Nocturne"
cp Resources/Info.plist "$app/Contents/Info.plist"
codesign --force --sign - "$app"

echo "Built $app"
