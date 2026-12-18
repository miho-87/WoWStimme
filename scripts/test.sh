#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")/.."
scripts/build.sh
app="${BUILD_DIR:-$HOME/Library/Developer/WoWStimme}/WoWStimme.app"/Contents/MacOS/WoWStimme
"$app" --test
"$app" --test --draft-only
"$app" --test --simulate-send --probe-focus
"${LUA:-lua}" Tests/Addon.lua
