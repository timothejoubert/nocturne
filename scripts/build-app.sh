#!/usr/bin/env bash
# Builds build.noindex/Nocturne.app from the Swift package (no Xcode project needed).
# The .noindex suffix keeps Spotlight from listing this copy next to the installed one.
# Usage: ./scripts/build-app.sh [--install]
#   --install  also replaces /Applications/Nocturne.app and launches it.
set -euo pipefail

install=false
case "${1:-}" in
  "") ;;
  --install) install=true ;;
  *) echo "Unknown option: $1 (expected --install)" >&2; exit 1 ;;
esac

cd "$(dirname "$0")/.."
swift build -c release

app="build.noindex/Nocturne.app"
rm -rf "$app"
mkdir -p "$app/Contents/MacOS" "$app/Contents/Resources"
cp "$(swift build -c release --show-bin-path)/Nocturne" "$app/Contents/MacOS/Nocturne"
cp Resources/Info.plist "$app/Contents/Info.plist"
cp Resources/AppIcon.icns "$app/Contents/Resources/AppIcon.icns"
codesign --force --sign - "$app"

echo "Built $app"

if $install; then
  target="/Applications/Nocturne.app"
  # Quit the running copy first: its gamma is restored when it exits.
  pkill -x Nocturne || true
  rm -rf "$target"
  cp -R "$app" "$target"
  open "$target"
  echo "Installed and launched $target"
fi
