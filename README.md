# TeXTap

English | [繁體中文](README.zh-TW.md)

A native macOS 13+ app that renders selected LaTeX math through **Services → Render LaTeX**. Supports Intel and Apple Silicon. The source selection is never replaced. Copy PNG explicitly replaces the clipboard with the resulting image.

<p align="center"><img src="docs/images/preview.png" width="420" alt="TeXTap floating card showing the rendered Gaussian integral with Copy, Save and close buttons"></p>

## Install

1. Download `TeXTap-vX.Y.Z.zip` from [Releases](../../releases/latest) and unzip it.
2. Move `TeXTap.app` into `/Applications` or `~/Applications` **before** opening it. Services are not registered for an app launched from Downloads.
3. Open it. TeXTap is not notarized because it is not signed with a paid Apple Developer ID, so macOS will say it cannot verify the developer. Choose **Done**, not **Move to Trash**.
4. Open **System Settings → Privacy & Security**, scroll to **Security**, and click **Open Anyway** next to TeXTap. Confirm with your password, then choose **Open**. This is only needed once.

Alternatively, remove the download quarantine flag for this app only:

```sh
xattr -dr com.apple.quarantine /Applications/TeXTap.app
```

Do not disable Gatekeeper globally. To check the download, compare `shasum -a 256 TeXTap-vX.Y.Z.zip` with the `.sha256` file attached to the release. If you prefer not to run an unsigned binary, build it from source instead.

## Build from source

On a Mac with Xcode 15+ (or compatible Command Line Tools) selected:

```sh
swift test
bash scripts/build-app.sh
open dist
```

If Command Line Tools are the active developer directory, `swift test` cannot find XCTest. Point only this command at Xcode instead of changing `xcode-select` globally (accept the Xcode license first with `sudo /Applications/Xcode.app/Contents/Developer/usr/bin/xcodebuild -license accept`):

```sh
DEVELOPER_DIR=/Applications/Xcode.app/Contents/Developer swift test
```

Move `dist/TeXTap.app` into `/Applications` or `~/Applications`, then launch it once. The build produces a universal, ad-hoc signed app. A locally built app has no quarantine flag, so it opens without the Gatekeeper steps above.

This is a Swift Package buildable with `swift build` or by opening `Package.swift` in Xcode. Use the build script to produce the actual `.app` with its Services registration; a bare SwiftPM executable does not register Services.

## How to use

1. Launch TeXTap once. Its first-run dialog explains Services setup; **TeXTap → How to Use TeXTap** reopens it.
2. Open **System Settings → Keyboard → Keyboard Shortcuts → Services**, expand **Text**, and enable **Render LaTeX**. You may assign a shortcut there.
3. In an app that exposes selected text to macOS Services, select a math fragment, for example `\frac{a}{b} + \sqrt{x}`.
4. Right-click and choose **Services → Render LaTeX**, or use the host app's **Services** menu.
5. A small card appears next to the pointer with the rendered math. The app you were in stays active, so you can keep reading or typing. Choose **Copy** to put the PNG on the clipboard or **Save…** to save it; click anywhere else, switch apps, or click **×** to close the card. Rendering another formula replaces it. The math is shown on white so black ink stays legible; the exported PNG has a transparent background and 16 logical pixels of padding at 2× resolution.

Raw math and one outer pair of `$…$`, `$$…$$`, `\(…\)`, or `\[…\]` are accepted. Whitespace is trimmed. Math is rendered in display style. Empty input and invalid/unsupported TeX show a short error with export disabled. Oversized input (over 16,384 characters) and images over 4096 logical pixels per side are rejected. Supported packages are base, AMS, newcommand, and undefined-command detection. Full documents, external files, HTML macros, URL macros, dynamic packages and arbitrary LaTeX packages are unsupported.

Services availability depends on the source app, selection type, and its context menu. Some apps provide Services only in their main menu; others do not expose selected text at all. This does not work in every app. Finder `.tex` files are not an input workflow.

If the service is missing: confirm the app is in Applications and has been launched, enable it in Keyboard settings, then quit/reopen the source app. If necessary run `/System/Library/CoreServices/pbs -flush` and log out/in. Avoid keeping multiple copies of TeXTap, including the one left in Downloads after unzipping: macOS may pick any copy to provide the service, and a quarantined copy in Downloads will not start. Delete extra copies.

## Privacy and security

Rendering uses a bundled, pinned MathJax 3.2.2 SVG renderer in a nonpersistent WKWebView. There is no CDN, runtime network dependency, telemetry, formula logging, external tool execution, or full LaTeX compilation. Formula content is passed as structured JavaScript arguments, never HTML or executable code. A restrictive Content Security Policy blocks network connections and external resources; navigation accepts file loads only. TeX packages that can load resources or inject markup are disabled. SVG glyph paths are rasterized locally to PNG. Formula content is transient in process memory; Save writes only the PNG to your chosen location. The application does not retain a history.

## Compatibility

Tested on Apple Silicon with macOS 27; CI builds and runs the test suite on Intel with macOS 15. macOS 13 has not been tested yet. Reports from other setups are welcome. See [docs/TESTING.md](docs/TESTING.md) for details.

## Development

```sh
python3 scripts/validate.py  # portable asset, policy and plist checks
swift test                  # macOS: normalization and real WKWebView PNG tests
bash scripts/build-app.sh   # macOS: universal bundle and signature checks
```

The app icon is drawn by `scripts/make-icon.swift`; run `swift scripts/make-icon.swift` to regenerate `Assets/AppIcon.icns` after changing it.

GitHub Actions runs these checks on every push and pull request and uploads the universal app as a build artifact. An optional Chromium smoke test for the renderer and the full test status are described in [docs/TESTING.md](docs/TESTING.md). To contribute, see [CONTRIBUTING.md](CONTRIBUTING.md).

## License

MIT licensed app code; MathJax has its own Apache 2.0 license. See [third-party notices](THIRD_PARTY_NOTICES.md).
