# TeXTap

A native macOS 13+ app that renders selected LaTeX math through **Services → Render LaTeX**. Supports Intel and Apple Silicon. The source selection is never replaced. Copy PNG explicitly replaces the clipboard with the resulting image.

## Build and install

On a Mac with Xcode 15+ (or compatible Command Line Tools) selected:

```sh
swift test
bash scripts/build-app.sh
open dist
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

GitHub Actions runs the Python and macOS checks on `macos-latest` and uploads the universal app. The project was authored in Linux/WSL without Xcode or a macOS SDK. Native compilation, WebKit tests, signing and Services invocation must be confirmed on macOS; CI configuration alone is not a successful CI run.

Local Linux validation passed the Python asset/policy/plist checks, JavaScript and shell syntax checks, and the Chromium smoke test against the vendored renderer (valid PNGs, black ink, transparent padding, invalid/unsafe input rejection, injection isolation, zero network requests). Native Swift tests and app builds have not been run here.

Before release, test on macOS 13 and a current macOS, on Intel and Apple Silicon: install/enable Services, invoke from TextEdit and another compatible app, check all delimiter styles and invalid input, confirm selection remains intact, copy/paste PNG transparency, save/cancel/overwrite, repeated invocations and window closure, and render with networking disconnected. Verify keyboard accessibility, dark appearance, large formula handling, and notarized distribution separately.

MIT licensed app code; MathJax has its own Apache 2.0 license. See [third-party notices](THIRD_PARTY_NOTICES.md).
