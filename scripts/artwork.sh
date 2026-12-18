#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")/.."
mkdir -p build/WoWStimme.iconset docs
swift scripts/Artwork.swift
iconutil -c icns build/WoWStimme.iconset -o Resources/WoWStimme.icns
cp build/WoWStimme.iconset/icon_128x128@2x.png docs/Icon.png
