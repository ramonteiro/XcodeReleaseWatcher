# Xcode Release Watcher

A lightweight macOS menu bar app that keeps an eye on [xcodereleases.com](https://xcodereleases.com) and shows the latest Xcode release right in your menu bar — e.g. `27.0 B3`.

![Xcode Release Watcher in the macOS menu bar](screenshot.png)

## Features

- **Menu bar label** with the latest version and release stage (`27.0 B3`, `26.6 RC1`, `26.6`)
- **Update indicator**: the icon switches to a hammer-with-clock symbol when your installed Xcode is older than the latest release
- **Release details** on click: release date, required macOS version, and your installed version
- **One-click download**: opens Apple's More Downloads page pre-searched for the release
- **Configurable polling**: every hour, every 6 hours, or daily (persisted)
- **Start at login** via `SMAppService`
- Menu-bar only — no Dock icon, no windows
- Sandboxed, with only the outgoing-network entitlement

## Requirements

- macOS 26.4+
- Xcode 27+ to build

## Building

```sh
git clone https://github.com/ramonteiro/XcodeReleaseWatcher.git
cd XcodeReleaseWatcher/xcReleaseWatcher
xcodebuild -scheme xcReleaseWatcher build
```

Or open `xcReleaseWatcher.xcodeproj` in Xcode and run.

## Testing

```sh
xcodebuild -scheme xcReleaseWatcher test
```

## License

[MIT](LICENSE)
