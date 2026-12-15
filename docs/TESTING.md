# Testing

English | [繁體中文](TESTING.zh-TW.md) · [Back to README](../README.md)

## Automated checks

```sh
python3 scripts/validate.py  # portable asset, policy and plist checks
swift test                  # macOS: normalization and real WKWebView PNG tests
bash scripts/build-app.sh   # macOS: universal bundle and signature checks
```

If Command Line Tools are the active developer directory, run `DEVELOPER_DIR=/Applications/Xcode.app/Contents/Developer swift test` (see the README).

GitHub Actions runs all three on `macos-15-intel` for every push and pull request and uploads the universal app as the `TeXTap-universal` artifact.

## Renderer smoke test (optional)

This Chromium-based test runs the bundled renderer directly, without macOS. It checks PNG output, transparent padding, black pixels, unsupported command rejection, structured-input isolation and that no network requests are made.

```sh
npm install --prefix /tmp/textap-check playwright@1.58.2
/tmp/textap-check/node_modules/.bin/playwright install chromium
NODE_PATH=/tmp/textap-check/node_modules node scripts/browser-test.cjs
```

These are development-only tools, not app dependencies.

## Test status

| Area | Result |
| --- | --- |
| `validate.py` | Passed |
| Universal build | Passed: x86_64 + arm64, minimum macOS 13.0, `codesign --verify` OK |
| `swift test` | 21 tests (layout, floating card, formula, renderer) pass on Apple Silicon (macOS 27); CI on Intel (macOS 15) passed through v0.1.2 |
| Install from Release | Browser download, move to Applications and **Open Anyway** work as described in the README |
| Services | Registered after install; **Render LaTeX** shows the floating card |
| Floating card | Appears 8 pt right of and 16 pt below the pointer; valid, wide and short formulas fit; invalid and empty input show an error with Copy/Save disabled |
| Source app keeps focus | TextEdit and the Dia browser stay frontmost after the service runs, both with TeXTap running and on a cold launch. macOS briefly activates TeXTap (about 0.1–0.3 s) before focus is handed back |
| Dismissal | Closes when another app becomes active; a second render replaces the card. Clicking outside and the × button need a manual check |
| Copy PNG | Copy writes the PNG and shows "Copied" (automated test). The clipboard PNG is 2× resolution with a transparent background (checked with v0.1.x) |
| Save PNG | Worked in v0.1.x; Save from the floating card needs a manual check |
| Dark appearance | Card uses the dark material; math stays on a white plate and remains legible |
| Selection intact | No `NSReturnTypes` are declared, so the service cannot replace the selection |
| Offline | Enforced by the CSP (`connect-src 'none'`) and disabled package loading; not tested with networking disconnected |
| Service during first-run dialog | v0.1.x: the dialog is dismissed and the preview opens; the app does not hang |

Manual UI checks were done on Apple Silicon with macOS 27.

### Not yet tested

- macOS 13
- Services and preview UI on Intel hardware (only the automated tests run there, in CI)
- Keyboard accessibility
- Floating card: clicking outside, the × button, Save, full-screen apps, Stage Manager and multiple displays (need real clicks)
- Notarized distribution

The linker warns that `libswiftCompatibilityPacks.a` lacks an x86_64 slice. The x86_64 build runs correctly under Rosetta and the tests pass on Intel in CI.

## Manual checklist before a release

On macOS 13 and a current macOS, on Intel and Apple Silicon:

- Install the app, enable **Render LaTeX**, and invoke it from TextEdit and another compatible app
- Check every delimiter style and invalid input
- Confirm the source selection is unchanged
- Paste a copied PNG and check its transparency
- Save, cancel and overwrite
- Invoke repeatedly: the new card replaces the old one; click outside, switch apps and press × to close it
- Confirm the source app keeps focus (a text field keeps its caret) on a warm and a cold launch
- Save from the card and confirm focus returns to the source app
- Render with networking disconnected
- Check dark appearance, large formulas and keyboard accessibility
