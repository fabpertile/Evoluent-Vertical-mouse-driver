#!/bin/bash
set -euo pipefail

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
APP_NAME="Evoluent Control"
APP_DIR="$ROOT/build/$APP_NAME.app"
EXECUTABLE="$ROOT/.build/release/EvoluentControl"

cd "$ROOT"
swift build -c release

rm -rf "$APP_DIR"
mkdir -p "$APP_DIR/Contents/MacOS" "$APP_DIR/Contents/Resources"
cp "$EXECUTABLE" "$APP_DIR/Contents/MacOS/EvoluentControl"
chmod +x "$APP_DIR/Contents/MacOS/EvoluentControl"

cat > "$APP_DIR/Contents/Info.plist" <<'PLIST'
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0">
<dict>
    <key>CFBundleExecutable</key>
    <string>EvoluentControl</string>
    <key>CFBundleIdentifier</key>
    <string>com.fabiopertile.evoluent-control</string>
    <key>CFBundleName</key>
    <string>Evoluent Control</string>
    <key>CFBundleDisplayName</key>
    <string>Evoluent Control</string>
    <key>CFBundlePackageType</key>
    <string>APPL</string>
    <key>CFBundleShortVersionString</key>
    <string>0.2</string>
    <key>CFBundleVersion</key>
    <string>2</string>
    <key>LSMinimumSystemVersion</key>
    <string>13.0</string>
    <key>NSInputMonitoringUsageDescription</key>
    <string>Evoluent Control reads the six buttons on your Evoluent VerticalMouse 4 so it can display and configure their actions.</string>
    <key>NSHighResolutionCapable</key>
    <true/>
</dict>
</plist>
PLIST

echo "Created: $APP_DIR"
