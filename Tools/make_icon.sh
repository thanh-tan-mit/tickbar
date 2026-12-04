#!/bin/bash
# Rebuilds Assets/AppIcon.icns from the SVG sources (needs macOS, swiftc and iconutil).
# Assets/AppIcon.svg is the full artwork; Assets/AppIcon-small.svg is a simplified
# version used for the 16 and 32 pixel renditions so the line stays legible.
set -euo pipefail
cd "$(dirname "$0")/.."
WORK="$(mktemp -d)"
trap 'rm -rf "$WORK"' EXIT
swiftc -O Tools/render_icon.swift -o "$WORK/render"
ICONSET="$WORK/AppIcon.iconset"
mkdir -p "$ICONSET"
render() { "$WORK/render" "$1" "$ICONSET/$2" "$3" >/dev/null; }
render Assets/AppIcon-small.svg icon_16x16.png 16
render Assets/AppIcon-small.svg icon_16x16@2x.png 32
render Assets/AppIcon-small.svg icon_32x32.png 32
render Assets/AppIcon.svg icon_32x32@2x.png 64
render Assets/AppIcon.svg icon_128x128.png 128
render Assets/AppIcon.svg icon_128x128@2x.png 256
render Assets/AppIcon.svg icon_256x256.png 256
render Assets/AppIcon.svg icon_256x256@2x.png 512
render Assets/AppIcon.svg icon_512x512.png 512
render Assets/AppIcon.svg icon_512x512@2x.png 1024
iconutil -c icns "$ICONSET" -o Assets/AppIcon.icns
echo "Wrote Assets/AppIcon.icns"
