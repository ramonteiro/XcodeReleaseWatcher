# Xcode Release Watcher

The latest Xcode release, always one glance away in your macOS menu bar.

<p align="center">
  <img src="screenshot.png" alt="Xcode Release Watcher showing 27.0 B3 in the menu bar with its dropdown open" width="540">
</p>

## At a glance

The menu bar label shows the newest Xcode from [xcodereleases.com](https://xcodereleases.com) in a compact form — `27.0 B3` for beta 3, `26.6 RC1` for a release candidate, plain `26.6` for a final release. When the Xcode installed on your Mac is older than the latest release, the hammer icon gains a clock badge so you can tell you're behind without clicking anything.

Opening the menu gives you the details and actions:

- **Release info** — release date, required macOS version, and your installed version, flagged with "update available" when it's behind
- **Download** — jumps to Apple's More Downloads page pre-searched for that exact release, so it's one click from sign-in to `.xip`
- **Refresh Now** and a **Fetch Frequency** of every hour, every 6 hours, or daily (remembered across launches)
- **Label Format** — pick how the menu bar reads: `27.0 B3`, `27.0 Beta 3`, `Xcode 27.0 B3`, `Xcode 27.0 Beta 3 (6 Jul 26)`, or icon only
- **Start at Login** to keep the watcher running

## How it works

- Polls `https://xcodereleases.com/data.json` (maintained by the Xcode Releases project), which lists every Xcode build newest-first
- Finds your installed Xcode through Launch Services and compares versions component-wise
- Menu-bar only: no Dock icon, no windows
- Fully sandboxed; the only entitlement is outgoing network access
- Settings persist in `UserDefaults`; login item registration uses `SMAppService`

## Requirements

- macOS 26.4 or later
- Xcode 27+ to build from source

## Building

```sh
git clone https://github.com/ramonteiro/XcodeReleaseWatcher.git
cd XcodeReleaseWatcher/xcReleaseWatcher
xcodebuild -scheme xcReleaseWatcher build
```

Or open `xcReleaseWatcher.xcodeproj` in Xcode and run.

Builds go to Xcode's default DerivedData location. Leave it that way — don't switch the
project to a relative build location, and never run the app day-to-day out of a build
directory. The app bundle doubles as the test target's `TEST_HOST`, so any build, test run,
or clean rewrites it; macOS kills a running app whose bundle is replaced, silently and
without a crash report.

## Testing

```sh
xcodebuild -scheme xcReleaseWatcher test
```

## Releasing

Once your changes are committed and pushed:

```sh
./scripts/release.sh 1.1   # bump the marketing version to 1.1 and tag v1.1
./scripts/release.sh       # reinstall the current version, build number only
```

The script refuses to run on a dirty tree or off `main`, bumps the build number, runs the
tests, builds Release into `~/Library/Caches` — outside the repo — signed with your Developer
ID and a secure timestamp, then swaps `/Applications/xcReleaseWatcher.app` and relaunches it.
It verifies the signature and that the login item still points at `/Applications` before
committing the bump. Settings survive the swap; the bundle identifier doesn't change.

It doesn't push, so finish with:

```sh
git push --follow-tags
```

## Project structure

```
xcReleaseWatcher/
├── Models/        XcodeRelease (API model + labels), FetchFrequency
├── Services/      API client, installed-Xcode inspector, login-item service
├── Support/       VersionNumber comparison
├── ViewModels/    ReleaseWatcherViewModel (polling, settings, state)
└── Views/         Menu bar dropdown content
xcReleaseWatcherTests/  Unit tests for models, services and view model
```

Services are protocol-backed and injected into the view model, so all logic is covered by fast, network-free unit tests.

## License

[MIT](LICENSE) © Raphael Monteiro
