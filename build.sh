#!/bin/zsh
# Builds the keyboard, signs it on this Mac only (ad-hoc), and installs it for this user.
# "./build.sh app" stops after the build and leaves build/VNENKey.app.
# "./build.sh installer" also builds the double-click installer. Add the path of a signed VNENKey.app to pack that one.
set -euo pipefail
cd "${0:A:h}"
if [[ "${2:-}" -ef build/VNENKey.app ]]; then echo "Move the signed app out of build/ first. This script rebuilds build/VNENKey.app." >&2; exit 1; fi
mkdir -p build

swiftc -O Sources/Telex.swift Tests/main.swift -o build/telex-tests && ./build/telex-tests
swiftc -O Sources/Telex.swift Sources/English.swift Sources/InputController.swift Tests/zed/main.swift \
  -framework InputMethodKit -o build/zed-tests && ./build/zed-tests

APP="build/VNENKey.app"
rm -rf "$APP" && mkdir -p "$APP/Contents/MacOS" "$APP/Contents/Resources"
cp Resources/Info.plist "$APP/Contents/" && cp -R Resources/en.lproj "$APP/Contents/Resources/"
for arch in arm64 x86_64; do
  swiftc -O -target $arch-apple-macos14.0 -module-name VNENKey Sources/Telex.swift Sources/English.swift \
    Sources/InputController.swift Sources/main.swift -framework InputMethodKit -o build/VNENKey-$arch
done
lipo -create build/VNENKey-arm64 build/VNENKey-x86_64 -output "$APP/Contents/MacOS/VNENKey"

# Menu bar icon for a macOS that does not draw the "VI" label from Info.plist.
swift Tools/make-icon.swift build/icon.iconset && iconutil -c icns build/icon.iconset -o "$APP/Contents/Resources/icon.icns"

codesign --force --sign - --entitlements Resources/VNENKey.entitlements "$APP"
if [[ "${1:-}" == app ]]; then echo "Built $APP"; exit; fi

if [[ "${1:-}" == installer ]]; then
  SETUP="build/Install VN-EN Key.app"
  rm -rf "$SETUP" && mkdir -p "$SETUP/Contents/MacOS" "$SETUP/Contents/Resources"
  cp Installer/Info.plist "$SETUP/Contents/" && cp -R "${2:-$APP}" "$SETUP/Contents/Resources/VNENKey.app"
  for arch in arm64 x86_64; do
    swiftc -O -target $arch-apple-macos14.0 -module-name Installer Installer/main.swift -o build/Installer-$arch
  done
  lipo -create build/Installer-arm64 build/Installer-x86_64 -output "$SETUP/Contents/MacOS/Installer"
  swift Installer/make-icon.swift build/app.iconset && iconutil -c icns build/app.iconset -o "$SETUP/Contents/Resources/AppIcon.icns"
  codesign --force --sign - "$SETUP"
  echo "Built $SETUP"; exit
fi

DEST="$HOME/Library/Input Methods/VNENKey.app"
pkill -x VNENKey || true
mkdir -p "${DEST:h}" && rm -rf "$DEST" && cp -R "$APP" "$DEST"
swift Tools/inputsource.swift enable "$DEST"
rm -rf build
echo "Installed to $DEST"
