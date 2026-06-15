#!/bin/bash
set -e

# Build a local GreenClipper.app bundle without a paid Apple Developer account.
# The resulting app is ad-hoc signed and runs only on this Mac.

cd "$(dirname "$0")/.."

echo "Generating app icon..."
swift scripts/generate_icon.swift

echo "Building icon set..."
ICONSET="scripts/AppIcon.iconset"
rm -rf "$ICONSET"
mkdir -p "$ICONSET"

# macOS app icon sizes
sips -z 16 16 scripts/icon_1024.png --out "$ICONSET/icon_16x16.png"
sips -z 32 32 scripts/icon_1024.png --out "$ICONSET/icon_16x16@2x.png"
sips -z 32 32 scripts/icon_1024.png --out "$ICONSET/icon_32x32.png"
sips -z 64 64 scripts/icon_1024.png --out "$ICONSET/icon_32x32@2x.png"
sips -z 128 128 scripts/icon_1024.png --out "$ICONSET/icon_128x128.png"
sips -z 256 256 scripts/icon_1024.png --out "$ICONSET/icon_128x128@2x.png"
sips -z 256 256 scripts/icon_1024.png --out "$ICONSET/icon_256x256.png"
sips -z 512 512 scripts/icon_1024.png --out "$ICONSET/icon_256x256@2x.png"
sips -z 512 512 scripts/icon_1024.png --out "$ICONSET/icon_512x512.png"
sips -z 1024 1024 scripts/icon_1024.png --out "$ICONSET/icon_512x512@2x.png"

iconutil -c icns "$ICONSET" -o scripts/AppIcon.icns
rm -rf "$ICONSET"

echo "Building release executable..."
swift build -c release

EXE="$(swift build -c release --show-bin-path)/GreenClipper"
APP="GreenClipper.app"

echo "Bundling $APP..."
rm -rf "$APP"
mkdir -p "$APP/Contents/MacOS"
mkdir -p "$APP/Contents/Resources"
cp "$EXE" "$APP/Contents/MacOS/GreenClipper"
cp scripts/AppIcon.icns "$APP/Contents/Resources/AppIcon.icns"

cat > "$APP/Contents/Info.plist" <<'EOF'
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0">
<dict>
    <key>CFBundleDevelopmentRegion</key>
    <string>en</string>
    <key>CFBundleExecutable</key>
    <string>GreenClipper</string>
    <key>CFBundleIconFile</key>
    <string>AppIcon</string>
    <key>CFBundleIconName</key>
    <string>AppIcon</string>
    <key>CFBundleIdentifier</key>
    <string>com.davidleo.GreenClipper</string>
    <key>CFBundleInfoDictionaryVersion</key>
    <string>6.0</string>
    <key>CFBundleName</key>
    <string>GreenClipper</string>
    <key>CFBundlePackageType</key>
    <string>APPL</string>
    <key>CFBundleShortVersionString</key>
    <string>0.2606.01</string>
    <key>CFBundleVersion</key>
    <string>1</string>
    <key>LSMinimumSystemVersion</key>
    <string>13.0</string>
    <key>LSUIElement</key>
    <true/>
</dict>
</plist>
EOF

echo "Ad-hoc signing $APP..."
codesign --force --deep --sign - "$APP"

echo "Done: $(pwd)/$APP"
