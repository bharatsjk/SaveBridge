#!/bin/bash
set -eu
app=outputs/SaveBridge.app
mkdir -p "$app/Contents/MacOS" work/cache
swiftc -target arm64-apple-macos14.0 -module-cache-path "$PWD/work/cache" Converter.swift Bridge.swift -o "$app/Contents/MacOS/SaveBridge"
cat > "$app/Contents/Info.plist" <<'PLIST'
<plist version="1.0"><dict>
<key>CFBundleExecutable</key><string>SaveBridge</string>
<key>CFBundleIdentifier</key><string>local.savebridge.oot</string>
<key>CFBundleName</key><string>SaveBridge</string>
<key>CFBundlePackageType</key><string>APPL</string>
<key>CFBundleVersion</key><string>1</string>
<key>LSMinimumSystemVersion</key><string>14.0</string>
</dict></plist>
PLIST
codesign --force --sign - "$app"
codesign --verify --strict "$app"
ditto -c -k --keepParent "$app" outputs/SaveBridge.zip
