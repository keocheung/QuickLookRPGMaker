#!/bin/sh
set -eu

cd "$(dirname "$0")"

xcodebuild \
  -project RPGMakerQuickLook.xcodeproj \
  -scheme RPGMakerQuickLook \
  -configuration Release \
  -derivedDataPath build

printf '\nBuilt app:\n%s\n' "$(pwd)/build/Build/Products/Release/QuickLookRPGMaker.app"
