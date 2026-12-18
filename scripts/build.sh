#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")/.."
app="${BUILD_DIR:-$HOME/Library/Developer/WoWStimme}/WoWStimme.app"
mkdir -p "$app/Contents/MacOS" "$app/Contents/Resources"
plutil -lint Resources/Info.plist
swiftc -swift-version 5 Sources/WoWStimme/*.swift Vendor/Blitztext/*.swift \
    -o "$app/Contents/MacOS/WoWStimme"
cp Resources/Info.plist "$app/Contents/"
cp Resources/{WoWStimme.icns,Wortschatz.json} "$app/Contents/Resources/"
cp Vendor/Blitztext/LICENSE "$app/Contents/Resources/Blitztext-LICENSE.txt"
codesign --force --sign - "$app"
codesign --verify --strict "$app"
echo "Build fertig unter $app"
