#!/bin/zsh
set -e
cd "${0:a:h}"
app=build/Vireo.app
rm -rf build
mkdir -p $app/Contents/MacOS $app/Contents/Resources build/Vireo.iconset
swiftc -O -swift-version 5 -target $(uname -m)-apple-macos14.0 Sources/*.swift Kit/*.swift -o $app/Contents/MacOS/Vireo
cp -R Mods $app/Contents/Resources/Mods
# The icon is optional: without Art/ the app shows a system bird symbol.
if [[ -f Art/Icon.png ]]; then
  cp Art/Logo.png $app/Contents/Resources/Logo.png
  for s in 16 32 128 256 512; do
    sips -z $s $s Art/Icon.png --out build/Vireo.iconset/icon_${s}x${s}.png >/dev/null
    sips -z $((s*2)) $((s*2)) Art/Icon.png --out build/Vireo.iconset/icon_${s}x${s}@2x.png >/dev/null
  done
  iconutil -c icns build/Vireo.iconset -o $app/Contents/Resources/Vireo.icns
fi
rm -rf build/Vireo.iconset
cat > $app/Contents/Info.plist <<PLIST
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0"><dict>
  <key>CFBundleName</key><string>Vireo</string>
  <key>CFBundleIdentifier</key><string>io.github.universalin.vireo</string>
  <key>CFBundleExecutable</key><string>Vireo</string>
  <key>CFBundleIconFile</key><string>Vireo</string>
  <key>CFBundlePackageType</key><string>APPL</string>
  <key>CFBundleShortVersionString</key><string>1.0.0</string>
  <key>LSMinimumSystemVersion</key><string>14.0</string>
  <key>LSUIElement</key><true/>
</dict></plist>
PLIST
codesign --force --sign - $app
echo "Hotovo: $app"
