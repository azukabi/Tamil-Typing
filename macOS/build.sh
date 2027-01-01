#!/bin/sh
# Builds "Tamil Typing.app" (runs on both) and a .dmg each for Apple Silicon and Intel. After editing ../shared/web, just run this again.
set -e
cd "$(dirname "$0")"
APP="Tamil Typing.app"; TMP=$(mktemp -d); VERSION=$(cat ../shared/version.txt)
rm -rf "$APP" Tamil-Typing-*.dmg; mkdir -p "$APP/Contents/MacOS" "$APP/Contents/Resources"
for ARCH in arm64 x86_64; do
  swiftc -O -target $ARCH-apple-macos13.3 main.swift ../shared/WebFiles.swift -o "$TMP/$ARCH" -framework AppKit -framework WebKit
done
lipo -create "$TMP/arm64" "$TMP/x86_64" -output "$APP/Contents/MacOS/Tamil"
cp -R ../shared/web "$APP/Contents/Resources/web"
swiftc -O ../shared/make_icon.swift -o "$TMP/make_icon"; "$TMP/make_icon" "$TMP/icon.png" 1024 mac
mkdir "$TMP/AppIcon.iconset"
for s in 16 32 128 256 512; do
  sips -z $s $s "$TMP/icon.png" --out "$TMP/AppIcon.iconset/icon_${s}x${s}.png" >/dev/null
  d=$((s*2)); sips -z $d $d "$TMP/icon.png" --out "$TMP/AppIcon.iconset/icon_${s}x${s}@2x.png" >/dev/null
done
iconutil -c icns "$TMP/AppIcon.iconset" -o "$APP/Contents/Resources/AppIcon.icns"
cat > "$APP/Contents/Info.plist" <<EOF
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0"><dict>
  <key>CFBundleName</key><string>Tamil Typing</string>
  <key>CFBundleDisplayName</key><string>Tamil Typing</string>
  <key>CFBundleIdentifier</key><string>com.amarlab.tamiltranslator</string>
  <key>CFBundleExecutable</key><string>Tamil</string>
  <key>CFBundleIconFile</key><string>AppIcon</string>
  <key>CFBundlePackageType</key><string>APPL</string>
  <key>CFBundleShortVersionString</key><string>$VERSION</string>
  <key>CFBundleVersion</key><string>1</string>
  <key>LSMinimumSystemVersion</key><string>13.3</string>
  <key>NSHighResolutionCapable</key><true/>
  <key>NSMicrophoneUsageDescription</key><string>Listens to your Tamil speech and writes it down on this Mac. Nothing is uploaded.</string>
</dict></plist>
EOF
codesign --force --deep --sign - "$APP"   # ad-hoc signature (required to run on Apple Silicon)

# one disk image per processor type: open it, drag Tamil Typing into Applications
for ARCH in arm64 x86_64; do
  [ $ARCH = arm64 ] && DMG=Tamil-Typing-$VERSION-Mac-AppleSilicon.dmg || DMG=Tamil-Typing-$VERSION-Mac-Intel.dmg
  D="$TMP/dmg-$ARCH"; mkdir "$D"; cp -R "$APP" "$D/"; ln -s /Applications "$D/Applications"
  cp "$TMP/$ARCH" "$D/$APP/Contents/MacOS/Tamil"
  codesign --force --deep --sign - "$D/$APP"
  rm -f "$DMG"; hdiutil create -quiet -volname "Tamil Typing" -srcfolder "$D" -fs HFS+ -format UDZO "$DMG"
  echo "Built: $(pwd)/$DMG"
done
rm -rf "$TMP"
