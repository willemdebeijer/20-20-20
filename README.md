<div align="center">
  <img src="assets/icon.svg" width="84" height="84" alt="20-20-20 app icon">
  <h1>20-20-20</h1>
  <p>A quiet, unobtrusive macOS menu bar timer for the <strong>20-20-20 rule</strong>.</p>
  <p>
    <img src="https://img.shields.io/badge/macOS-13%2B-000000?style=flat-square&logo=apple&logoColor=white" alt="macOS 13+">
    <img src="https://img.shields.io/badge/Swift-6.0-F05138?style=flat-square&logo=swift&logoColor=white" alt="Swift 6.0">
    <img src="https://img.shields.io/badge/Dependencies-Zero-2ea44f?style=flat-square" alt="Zero Dependencies">
    <a href="LICENSE"><img src="https://img.shields.io/badge/License-MIT-blue?style=flat-square" alt="MIT License"></a>
  </p>
</div>

<p align="center">
  <img src="assets/preview.png" width="680" alt="20-20-20 menu bar states in Light and Dark Mode">
</p>

Every 20 minutes, look away for 20 seconds at something ~20 feet away.

Most eye-break apps take over your screen with full-screen overlays, banners, or loud alerts. **20-20-20** lives quietly in the top-right macOS menu bar as a tiny clock icon—no pop-ups, no Dock icon, no notifications, and no sound.

## How It Works

- **Countdown**: A crisp monochrome circular clock starts completely filled and empties clockwise over 20 minutes. It adapts automatically to macOS Light Mode, Dark Mode, and translucent menu bar tinting.
- **Break due**: When time is up, the empty ring switches to a subtle **orange highlight circle** and stays orange until you acknowledge it.
- **One-click restart**: When the icon is orange, a single **left-click** immediately starts the next 20-minute cycle—no popover or confirmation dialog.
- **Quick status menu**: **Left-click** while counting down (or **right-click** anytime) to open a minimal menu with a live ticking countdown, **Restart Timer**, **Pause / Resume**, **Start at Login**, and **Quit**.
- **Native & lightweight**: Pure Swift + AppKit, zero third-party dependencies, and negligible CPU/battery usage.

> **Tip**: Hold **`⌘` (Command)** and drag the icon to place it right next to your Battery, Wi-Fi, or Bluetooth icons. macOS remembers its position across restarts.

## Installation

### Requirements

- macOS 13.0 (Ventura) or later
- Xcode Command Line Tools (`xcode-select --install`)

### Build & Install

```bash
git clone https://github.com/willemdebeijer/20-20-20.git
cd 20-20-20
./Scripts/build-app.sh --install --launch
```

This compiles a release binary, bundles `/Applications/20-20-20.app`, and launches it in your menu bar. To start it automatically when you log in, click the menu bar icon and enable **Start at Login** (or run):

```bash
/Applications/20-20-20.app/Contents/MacOS/20-20-20 --enable-login-item
```

### Build Only (without installing)

```bash
./Scripts/build-app.sh
```

The standalone bundle is written to `dist/20-20-20.app`.

## Quick Preview

Watch a full countdown cycle in 10 seconds without waiting 20 minutes:

```bash
./dist/20-20-20.app/Contents/MacOS/20-20-20 --seconds 10
```

## Architecture

```text
Sources/
├── TimerCore/
│   └── BreakTimer.swift           # Pure, deterministic countdown state machine
└── App/
    ├── main.swift                 # Accessory-mode NSApplication entry point & CLI flags
    ├── AppDelegate.swift          # NSStatusItem lifecycle, live menu countdown & App Nap handling
    ├── MenuBarIconRenderer.swift  # Core Graphics / NSBezierPath vector clock renderer
    └── LoginItemManager.swift     # Native SMAppService "Start at Login" integration
Tests/
└── TimerCoreTests/
    └── BreakTimerTests.swift      # Swift Testing unit test suite
Scripts/
└── build-app.sh                   # Release build, .icns icon generator & .app packager
```

## Development

Run the unit test suite:

```bash
swift test
```

See [CONTRIBUTING.md](CONTRIBUTING.md) for guidelines on contributing.

## License

Released under the [MIT License](LICENSE).
