# Contributing to 20-20-20

Contributions, bug reports, and ideas are welcome. This project is intentionally small, native, and distraction-free, so changes should preserve that philosophy:

- **Zero pop-ups or interruptions**: No alerts, banners, Dock icons, or sounds.
- **Native and lightweight**: Pure Swift + AppKit with zero third-party dependencies.
- **Minimal UI**: Keep the menu bar icon crisp and the menu concise.

## Development Setup

Requirements:
- macOS 13.0 or later
- Xcode Command Line Tools (Swift 6.0+)

Clone the repository and run tests:

```bash
swift test
```

Build and run a local `.app` bundle:

```bash
./Scripts/build-app.sh --launch
```

To test a full countdown cycle in 10 seconds without waiting 20 minutes:

```bash
./dist/20-20-20.app/Contents/MacOS/20-20-20 --seconds 10
```

## Project Layout

- `Sources/TimerCore/` — Pure, testable timer state machine (`BreakTimer`) with no AppKit dependency.
- `Sources/App/` — macOS menu bar UI (`AppDelegate`, `MenuBarIconRenderer`, `LoginItemManager`, `main`).
- `Tests/TimerCoreTests/` — Unit tests using Swift Testing.
- `Scripts/build-app.sh` — Builds the release binary, generates `AppIcon.icns`, and packages `dist/20-20-20.app`.

## Pull Requests

1. Keep PRs focused on a single improvement or fix.
2. Add or update unit tests in `Tests/TimerCoreTests/` for any timer logic changes.
3. Verify both `swift test` and `./Scripts/build-app.sh` succeed before opening a PR.
