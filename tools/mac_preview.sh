#!/bin/sh
# Builds the same SwiftUI sources as a Mac app in a phone-sized window, for a quick look
# without Xcode. Not the iOS app: no haptics, Mac controls. Extra args are passed to the app.
set -e
cd "$(dirname "$0")/.."
app="${TMPDIR:-/tmp}/BuildABotPreview.app"
rm -rf "$app"; mkdir -p "$app/Contents/MacOS" "$app/Contents/Resources"
swiftc -O -D DEBUG -target arm64-apple-macosx14.0 -swift-version 5 -parse-as-library \
  -o "$app/Contents/MacOS/BuildABot" BuildABot/Core/*.swift BuildABot/App/*.swift
cp BuildABot/Resources/game-data.json "$app/Contents/Resources/"
cp BuildABot/Resources/Fonts/*.ttf "$app/Contents/Resources/" 2>/dev/null || true
cat > "$app/Contents/Info.plist" <<PL
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0"><dict>
<key>CFBundleExecutable</key><string>BuildABot</string>
<key>CFBundleIdentifier</key><string>com.wenzelrobotics.buildabot.macpreview</string>
<key>CFBundleName</key><string>Build-a-Bot Preview</string>
<key>CFBundlePackageType</key><string>APPL</string>
<key>NSPrincipalClass</key><string>NSApplication</string>
</dict></plist>
PL
echo "$app"
