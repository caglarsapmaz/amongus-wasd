#!/bin/zsh
# AmongUs WASD — Copyright (c) 2026 Çağlar Sapmaz, MIT License.
# AmongUs WASD.app'i derler, ikonunu üretir, ad-hoc imzalar ve paylaşılabilir zip hazırlar.
set -e
cd "$(dirname "$0")"
APP="build/AmongUs WASD.app"
rm -rf "$APP" build/AppIcon.iconset build/dist
mkdir -p "$APP/Contents/MacOS" "$APP/Contents/Resources"
# -target olmazsa uygulama yalnızca derlendiği macOS sürümünde ve üstünde açılır.
swiftc -O -swift-version 5 -target arm64-apple-macos13.0 main.swift Strings.swift -o "$APP/Contents/MacOS/AmongUsWASD"
otool -l "$APP/Contents/MacOS/AmongUsWASD" | grep -q "minos 13.0" || { echo "HATA: minos 13.0 değil"; exit 1; }
if [ -f AppIcon.icns ]; then
  cp AppIcon.icns "$APP/Contents/Resources/AppIcon.icns"   # tasarımcının hazır ikonu
else
  swift make_icon.swift build/AppIcon.iconset
  iconutil -c icns build/AppIcon.iconset -o "$APP/Contents/Resources/AppIcon.icns"
fi
cat > "$APP/Contents/Info.plist" <<PLIST
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0"><dict>
  <key>CFBundleName</key><string>AmongUs WASD</string>
  <key>CFBundleDisplayName</key><string>AmongUs WASD</string>
  <key>CFBundleIdentifier</key><string>io.github.caglarsapmaz.amongus-wasd</string>
  <key>CFBundleExecutable</key><string>AmongUsWASD</string>
  <key>CFBundleIconFile</key><string>AppIcon</string>
  <key>CFBundlePackageType</key><string>APPL</string>
  <key>CFBundleShortVersionString</key><string>2.3.4</string>
  <key>CFBundleVersion</key><string>11</string>
  <key>NSHumanReadableCopyright</key><string>© 2026 Çağlar Sapmaz · MIT License</string>
  <key>CFBundleDevelopmentRegion</key><string>en</string>
  <key>CFBundleLocalizations</key><array><string>en</string><string>tr</string><string>es</string><string>pt</string><string>de</string><string>fr</string><string>ru</string></array>
  <key>LSMinimumSystemVersion</key><string>13.0</string>
  <key>LSApplicationCategoryType</key><string>public.app-category.utilities</string>
  <key>NSHighResolutionCapable</key><true/>
</dict></plist>
PLIST
codesign --force -s - "$APP"

# Paylaşmak için: uygulama + kurulum notu tek zip'te
mkdir -p "build/dist/AmongUs WASD"
cp -R "$APP" "build/dist/AmongUs WASD/"
cp "Kurulum - Install.txt" LICENSE "build/dist/AmongUs WASD/"
(cd build/dist && ditto -c -k --keepParent "AmongUs WASD" "../AmongUs-WASD.zip")
echo "OK: $APP ve build/AmongUs-WASD.zip"
