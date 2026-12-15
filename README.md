# TeXTap

English | [繁體中文](README.zh-TW.md)

A native macOS 13+ app that renders selected LaTeX math through **Services → Render LaTeX**. Supports Intel and Apple Silicon. The source selection is never replaced. Copy PNG explicitly replaces the clipboard with the resulting image.

## Build and install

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

Move `dist/TeXTap.app` into `/Applications` or `~/Applications`, then launch it once. The build produces a universal, ad-hoc signed app. It is not notarized or Developer ID signed; public distribution requires signing and notarization. Do not disable Gatekeeper globally. CI artifacts are development builds; for a local install, building from source is recommended.

This is a Swift Package buildable with `swift build` or by opening `Package.swift` in Xcode. Use the build script to produce the actual `.app` with its Services registration; a bare SwiftPM executable does not register Services.

## How to use

1. Launch TeXTap once. Its first-run dialog explains Services setup; **TeXTap → How to Use TeXTap** reopens it.
2. Open **System Settings → Keyboard → Keyboard Shortcuts → Services**, expand **Text**, and enable **Render LaTeX**. You may assign a shortcut there.
3. In an app that exposes selected text to macOS Services, select a math fragment, for example `\frac{a}{b} + \sqrt{x}`.
4. Right-click and choose **Services → Render LaTeX**, or use the host app's **Services** menu.
5. In the native preview choose **Copy PNG**, **Save PNG…**, or **Close**. White preview backing makes black math legible; the exported PNG has a transparent background and 16 logical pixels of padding at 2× resolution.

Raw math and one outer pair of `$…$`, `$$…$$`, `\(…\)`, or `\[…\]` are accepted. Whitespace is trimmed. Math is rendered in display style. Empty input and invalid/unsupported TeX show a short error with export disabled. Oversized input (over 16,384 characters) and images over 4096 logical pixels per side are rejected. Supported packages are base, AMS, newcommand, and undefined-command detection. Full documents, external files, HTML macros, URL macros, dynamic packages and arbitrary LaTeX packages are unsupported.

Services availability depends on the source app, selection type, and its context menu. Some apps provide Services only in their main menu; others do not expose selected text at all. This does not work in every app. Finder `.tex` files are not an input workflow.

If the service is missing: confirm the app is in Applications and has been launched, enable it in Keyboard settings, then quit/reopen the source app. If necessary run `/System/Library/CoreServices/pbs -flush` and log out/in. Avoid keeping multiple installed copies of TeXTap.

## Privacy and security

Rendering uses a bundled, pinned MathJax 3.2.2 SVG renderer in a nonpersistent WKWebView. There is no CDN, runtime network dependency, telemetry, formula logging, external tool execution, or full LaTeX compilation. Formula content is passed as structured JavaScript arguments, never HTML or executable code. A restrictive Content Security Policy blocks network connections and external resources; navigation accepts file loads only. TeX packages that can load resources or inject markup are disabled. SVG glyph paths are rasterized locally to PNG. Formula content is transient in process memory; Save writes only the PNG to your chosen location. The application does not retain a history.

## Validation

```sh
python3 scripts/validate.py  # portable asset, policy and plist checks
swift test                  # macOS: normalization and actual WKWebView PNG tests
bash scripts/build-app.sh   # macOS: universal bundle and signature checks
```

An optional Linux/Chromium smoke test exercises the actual bundled renderer (not a WebKit substitute):

```sh
npm install --prefix /tmp/textap-check playwright@1.58.2
/tmp/textap-check/node_modules/.bin/playwright install chromium
NODE_PATH=/tmp/textap-check/node_modules node scripts/browser-test.cjs
```

These are development-only tools, not app dependencies. The smoke test checks PNG output, alpha padding, black pixels, unsupported command rejection, structured-input isolation and absence of network requests.

GitHub Actions runs the Python and macOS checks on `macos-latest` and uploads the universal app.

### Test status

The project was authored in Linux/WSL. Linux validation passed the Python asset/policy/plist checks, JavaScript and shell syntax checks, and the Chromium smoke test against the vendored renderer.

Tested on real hardware on 2026-12-15 (macOS 27.0.1, Apple Silicon):

| Area | Result |
| --- | --- |
| `validate.py` | Passed |
| Universal build | Passed: x86_64 + arm64, minimum macOS 13.0, `codesign --verify` OK |
| `swift test` | 5/5 passed (normalization and real WKWebView PNG tests) |
| Renderer on x86_64 | Passed under Rosetta |
| Services | Registered after install; **Render LaTeX** opens a preview |
| Preview | Valid formulas render; invalid input shows an error with Copy/Save disabled |
| Copy PNG | Clipboard PNG is 2× resolution with a transparent background |
| Save PNG | Works |
| Dark appearance | Preview remains legible |
| Selection intact | No `NSReturnTypes` are declared, so the service cannot replace the selection |
| Offline | Enforced by the CSP (`connect-src 'none'`) and disabled package loading; not tested with networking disconnected |
| Service during first-run dialog | The dialog is dismissed and the preview opens; the app does not hang |

Not yet tested: Intel hardware, macOS 13, keyboard accessibility, and notarized distribution. The linker warns that `libswiftCompatibilityPacks.a` lacks an x86_64 slice; the x86_64 build ran correctly under Rosetta, but this should be confirmed on Intel hardware.

MIT licensed app code; MathJax has its own Apache 2.0 license. See [third-party notices](THIRD_PARTY_NOTICES.md).
