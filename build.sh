#!/bin/bash
# Builds build/Claudematic.app and build/Claudematic.zip for Apple silicon and Intel Macs.
set -euo pipefail
cd "$(dirname "$0")"
build=(swift build -c release --arch arm64 --arch x86_64)
"${build[@]}" --product Claudematic
# Signing fails on the Finder tags macOS adds inside synced folders such as Desktop,
# so the app is put together and signed in a temporary folder.
stage="$(mktemp -d)"
trap 'rm -rf "$stage"' EXIT
app="$stage/Claudematic.app"
mkdir -p "$app/Contents/MacOS" "$app/Contents/Resources"
cp Resources/AppIcon.icns "$app/Contents/Resources/"
cp "$("${build[@]}" --show-bin-path)/Claudematic" "$app/Contents/MacOS/Claudematic"
cat > "$app/Contents/Info.plist" <<'P'
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0"><dict>
<key>CFBundleIdentifier</key><string>local.claudematic</string>
<key>CFBundleName</key><string>Claudematic</string>
<key>CFBundleExecutable</key><string>Claudematic</string>
<key>CFBundleIconFile</key><string>AppIcon</string>
<key>CFBundlePackageType</key><string>APPL</string>
<key>CFBundleShortVersionString</key><string>1.3</string>
<key>CFBundleVersion</key><string>4</string>
<key>CFBundleDevelopmentRegion</key><string>en</string>
<key>CFBundleLocalizations</key><array><string>en</string><string>tr</string></array>
<key>LSMinimumSystemVersion</key><string>14.0</string>
<key>LSUIElement</key><true/>
</dict></plist>
P
# Drops debug symbols, which hold paths from this computer.
strip -S -x "$app/Contents/MacOS/Claudematic"
codesign --force --options runtime --sign - "$app"
codesign --verify --strict "$app"
mkdir -p build
rm -rf build/Claudematic.app build/Claudematic.zip
ditto -c -k --keepParent "$app" build/Claudematic.zip
ditto "$app" build/Claudematic.app
echo "Hazır: build/Claudematic.app ve build/Claudematic.zip"
