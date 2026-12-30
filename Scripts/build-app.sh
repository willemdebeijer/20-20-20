#!/usr/bin/env bash
set -euo pipefail

ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
APP_NAME="20-20-20"
BUNDLE_ID="com.local.twenty-twenty-twenty"
DIST_DIR="$ROOT_DIR/dist"
APP_BUNDLE="$DIST_DIR/$APP_NAME.app"
CONTENTS_DIR="$APP_BUNDLE/Contents"
MACOS_DIR="$CONTENTS_DIR/MacOS"
RESOURCES_DIR="$CONTENTS_DIR/Resources"

INSTALL=false
LAUNCH=false

for arg in "$@"; do
    case "$arg" in
        --install) INSTALL=true ;;
        --launch) LAUNCH=true ;;
        *)
            echo "Unknown option: $arg" >&2
            echo "Usage: $0 [--install] [--launch]" >&2
            exit 1
            ;;
    esac
done

echo "Building $APP_NAME (release)..."
cd "$ROOT_DIR"
swift build -c release

BIN_DIR="$(swift build -c release --show-bin-path)"
BINARY="$BIN_DIR/$APP_NAME"

if [[ ! -f "$BINARY" ]]; then
    echo "Expected binary not found at $BINARY" >&2
    exit 1
fi

rm -rf "$APP_BUNDLE"
mkdir -p "$MACOS_DIR" "$RESOURCES_DIR"

cp "$BINARY" "$MACOS_DIR/$APP_NAME"
chmod +x "$MACOS_DIR/$APP_NAME"

# Generate a crisp macOS .icns icon matching the menu bar clock style.
ICONSET_DIR="$(mktemp -d)/AppIcon.iconset"
mkdir -p "$ICONSET_DIR"

swift - "$ICONSET_DIR" <<'SWIFT'
import AppKit
import Foundation

let iconsetPath = CommandLine.arguments[1]
let sizes: [(String, Int)] = [
    ("icon_16x16.png", 16),
    ("icon_16x16@2x.png", 32),
    ("icon_32x32.png", 32),
    ("icon_32x32@2x.png", 64),
    ("icon_128x128.png", 128),
    ("icon_128x128@2x.png", 256),
    ("icon_256x256.png", 256),
    ("icon_256x256@2x.png", 512),
    ("icon_512x512.png", 512),
    ("icon_512x512@2x.png", 1024),
]

for (filename, px) in sizes {
    let rep = NSBitmapImageRep(
        bitmapDataPlanes: nil,
        pixelsWide: px,
        pixelsHigh: px,
        bitsPerSample: 8,
        samplesPerPixel: 4,
        hasAlpha: true,
        isPlanar: false,
        colorSpaceName: .deviceRGB,
        bytesPerRow: 0,
        bitsPerPixel: 0
    )!
    rep.size = NSSize(width: px, height: px)

    NSGraphicsContext.saveGraphicsState()
    NSGraphicsContext.current = NSGraphicsContext(bitmapImageRep: rep)

    let size = CGFloat(px)
    let inset = size * 0.09
    let bgRect = NSRect(x: inset, y: inset, width: size - inset * 2, height: size - inset * 2)
    let corner = bgRect.width * 0.225

    // Subtle dark charcoal squircle background
    let bgPath = NSBezierPath(roundedRect: bgRect, xRadius: corner, yRadius: corner)
    let gradient = NSGradient(
        starting: NSColor(srgbRed: 0.16, green: 0.17, blue: 0.19, alpha: 1.0),
        ending: NSColor(srgbRed: 0.10, green: 0.11, blue: 0.12, alpha: 1.0)
    )
    gradient?.draw(in: bgPath, angle: -90)

    let center = NSPoint(x: size / 2, y: size / 2)
    let ringRadius = bgRect.width * 0.34
    let ringWidth = max(1.0, bgRect.width * 0.055)
    let innerRadius = bgRect.width * 0.25

    // Outer white ring
    let ringRect = NSRect(
        x: center.x - ringRadius,
        y: center.y - ringRadius,
        width: ringRadius * 2,
        height: ringRadius * 2
    )
    let ringPath = NSBezierPath(ovalIn: ringRect)
    ringPath.lineWidth = ringWidth
    NSColor.white.withAlphaComponent(0.95).setStroke()
    ringPath.stroke()

    // 75% remaining clock wedge in warm amber-white
    let wedge = NSBezierPath()
    wedge.move(to: center)
    wedge.appendArc(
        withCenter: center,
        radius: innerRadius,
        startAngle: 0,
        endAngle: 90,
        clockwise: true
    )
    wedge.close()
    NSColor(srgbRed: 1.0, green: 0.584, blue: 0.0, alpha: 1.0).setFill()
    wedge.fill()

    NSGraphicsContext.restoreGraphicsState()

    let outURL = URL(fileURLWithPath: iconsetPath).appendingPathComponent(filename)
    try rep.representation(using: .png, properties: [:])!.write(to: outURL)
}
SWIFT

if command -v iconutil >/dev/null 2>&1; then
    iconutil -c icns "$ICONSET_DIR" -o "$RESOURCES_DIR/AppIcon.icns"
fi
rm -rf "$(dirname "$ICONSET_DIR")"

cat > "$CONTENTS_DIR/Info.plist" <<PLIST
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0">
<dict>
    <key>CFBundleDevelopmentRegion</key>
    <string>en</string>
    <key>CFBundleDisplayName</key>
    <string>$APP_NAME</string>
    <key>CFBundleExecutable</key>
    <string>$APP_NAME</string>
    <key>CFBundleIconFile</key>
    <string>AppIcon</string>
    <key>CFBundleIdentifier</key>
    <string>$BUNDLE_ID</string>
    <key>CFBundleInfoDictionaryVersion</key>
    <string>6.0</string>
    <key>CFBundleName</key>
    <string>$APP_NAME</string>
    <key>CFBundlePackageType</key>
    <string>APPL</string>
    <key>CFBundleShortVersionString</key>
    <string>1.0.0</string>
    <key>CFBundleVersion</key>
    <string>1</string>
    <key>LSMinimumSystemVersion</key>
    <string>13.0</string>
    <key>LSUIElement</key>
    <true/>
    <key>NSHighResolutionCapable</key>
    <true/>
    <key>NSPrincipalClass</key>
    <string>NSApplication</string>
</dict>
</plist>
PLIST

codesign --force --deep --sign - "$APP_BUNDLE" >/dev/null 2>&1 || true

echo "Built app bundle at: $APP_BUNDLE"

TARGET_APP="$APP_BUNDLE"
if [[ "$INSTALL" == true ]]; then
    echo "Installing to /Applications/$APP_NAME.app..."
    rm -rf "/Applications/$APP_NAME.app"
    cp -R "$APP_BUNDLE" "/Applications/$APP_NAME.app"
    TARGET_APP="/Applications/$APP_NAME.app"
    echo "Installed at: $TARGET_APP"
fi

if [[ "$LAUNCH" == true ]]; then
    echo "Launching $TARGET_APP..."
    open "$TARGET_APP"
fi
