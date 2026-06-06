#!/bin/sh
set -eu

cd "$(dirname "$0")"

APP_SOURCE="$(pwd)/build/Build/Products/Release/QuickLookRPGMaker.app"
APP_DEST="$HOME/Applications/QuickLookRPGMaker.app"
OLD_APP_SOURCE="$(pwd)/build/Build/Products/Release/RPGMakerQuickLook.app"
OLD_APP_DEST="$HOME/Applications/RPGMakerQuickLook.app"
LSREGISTER="/System/Library/Frameworks/CoreServices.framework/Versions/Current/Frameworks/LaunchServices.framework/Versions/Current/Support/lsregister"

if [ ! -d "$APP_SOURCE" ]; then
  echo "Build the app first: ./build-local.sh" >&2
  exit 1
fi

mkdir -p "$HOME/Applications"

pluginkit -r "$APP_SOURCE/Contents/PlugIns/RPGMakerThumbnailExtension.appex" 2>/dev/null || true
pluginkit -r "$APP_SOURCE/Contents/PlugIns/RPGMakerPreviewExtension.appex" 2>/dev/null || true
pluginkit -r "$APP_SOURCE/Contents/PlugIns/RPGMakerActionExtension.appex" 2>/dev/null || true
if [ -d "$OLD_APP_SOURCE" ]; then
  pluginkit -r "$OLD_APP_SOURCE/Contents/PlugIns/RPGMakerThumbnailExtension.appex" 2>/dev/null || true
  pluginkit -r "$OLD_APP_SOURCE/Contents/PlugIns/RPGMakerPreviewExtension.appex" 2>/dev/null || true
  pluginkit -r "$OLD_APP_SOURCE/Contents/PlugIns/RPGMakerActionExtension.appex" 2>/dev/null || true
fi
if [ -d "$APP_DEST" ]; then
  pluginkit -r "$APP_DEST/Contents/PlugIns/RPGMakerThumbnailExtension.appex" 2>/dev/null || true
  pluginkit -r "$APP_DEST/Contents/PlugIns/RPGMakerPreviewExtension.appex" 2>/dev/null || true
  pluginkit -r "$APP_DEST/Contents/PlugIns/RPGMakerActionExtension.appex" 2>/dev/null || true
fi
if [ -d "$OLD_APP_DEST" ]; then
  pluginkit -r "$OLD_APP_DEST/Contents/PlugIns/RPGMakerThumbnailExtension.appex" 2>/dev/null || true
  pluginkit -r "$OLD_APP_DEST/Contents/PlugIns/RPGMakerPreviewExtension.appex" 2>/dev/null || true
  pluginkit -r "$OLD_APP_DEST/Contents/PlugIns/RPGMakerActionExtension.appex" 2>/dev/null || true
fi

rm -rf "$APP_DEST"
rm -rf "$OLD_APP_DEST"
cp -R "$APP_SOURCE" "$APP_DEST"

"$LSREGISTER" -f -R "$APP_DEST"
pluginkit -a "$APP_DEST/Contents/PlugIns/RPGMakerThumbnailExtension.appex"
pluginkit -a "$APP_DEST/Contents/PlugIns/RPGMakerPreviewExtension.appex"
pluginkit -a "$APP_DEST/Contents/PlugIns/RPGMakerActionExtension.appex"
pluginkit -e use -i local.rpgmaker.quicklook.thumbnail
pluginkit -e use -i local.rpgmaker.quicklook.preview
pluginkit -e use -i local.rpgmaker.quicklook.action
if [ -x /System/Library/CoreServices/pbs ]; then
  /System/Library/CoreServices/pbs -flush >/dev/null
  LANGUAGES="$(defaults read -g AppleLanguages 2>/dev/null | sed -n 's/^[[:space:]]*"\([^"]*\)".*/\1/p')"
  if [ -n "$LANGUAGES" ]; then
    for LANGUAGE in $LANGUAGES; do
      /System/Library/CoreServices/pbs -update "$LANGUAGE" >/dev/null || true
    done
  else
    /System/Library/CoreServices/pbs -update English >/dev/null || true
  fi
fi
qlmanage -r
qlmanage -r cache

printf '\nInstalled:\n%s\n\nTry:\nqlmanage -p /path/to/file.rpgmvp\n\nFinder Quick Action:\nRight click a selected .rpgmvp/.png_ file, then Quick Actions > Convert to PNG.\n' "$APP_DEST"
