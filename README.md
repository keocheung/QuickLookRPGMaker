# RPG Maker Quick Look

Command-line build for a macOS app that installs Quick Look thumbnail and preview extensions for RPG Maker encrypted PNG files:

- `.rpgmvp`
- `.png_`

The preview is no-key image restoration only. It mirrors the JavaScript project behavior: drop the RPG Maker fake header and encrypted PNG header bytes, then restore the standard first 16 PNG bytes.

The app can also convert files to ordinary PNG:

- Open `.rpgmvp` / `.png_` files with `RPGMakerQuickLook.app`.
- Drag `.rpgmvp` / `.png_` files onto `RPGMakerQuickLook.app`.
- Or use the bundled Finder Quick Action named `Convert to PNG`.

Converted files are written next to the originals. Existing PNG files are not overwritten; the app adds a `-converted` suffix when needed.

## Build

```sh
cd QuickLook
./build-local.sh
```

The built app will be here:

```sh
QuickLook/build/Build/Products/Release/RPGMakerQuickLook.app
```

## Install Locally

```sh
cd QuickLook
./install-local.sh
```

Then select a `.rpgmvp` or `.png_` file in Finder and press Space.

To convert through the app:

```sh
open -a ~/Applications/RPGMakerQuickLook.app /path/to/file.rpgmvp
```

For direct command-line testing:

```sh
qlmanage -p /path/to/file.rpgmvp
qlmanage -t -s 512 -o /tmp /path/to/file.rpgmvp
```
