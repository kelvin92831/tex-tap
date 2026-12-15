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
| `swift test` | Passed on Apple Silicon (macOS 27) and in CI on Intel (macOS 15) |
| Install from Release | Browser download, move to Applications and **Open Anyway** work as described in the README |
| Services | Registered after install; **Render LaTeX** opens a preview |
| Preview | Valid formulas render; invalid input shows an error with Copy/Save disabled |
| Copy PNG | Clipboard PNG is 2× resolution with a transparent background |
| Save PNG | Works |
| Dark appearance | Preview remains legible |
| Selection intact | No `NSReturnTypes` are declared, so the service cannot replace the selection |
| Offline | Enforced by the CSP (`connect-src 'none'`) and disabled package loading; not tested with networking disconnected |
| Service during first-run dialog | The dialog is dismissed and the preview opens; the app does not hang |

Manual UI checks were done on Apple Silicon with macOS 27.

### Not yet tested

- macOS 13
- Services and preview UI on Intel hardware (only the automated tests run there, in CI)
- Keyboard accessibility
- Notarized distribution

The linker warns that `libswiftCompatibilityPacks.a` lacks an x86_64 slice. The x86_64 build runs correctly under Rosetta and the tests pass on Intel in CI.

## Manual checklist before a release

On macOS 13 and a current macOS, on Intel and Apple Silicon:

- Install the app, enable **Render LaTeX**, and invoke it from TextEdit and another compatible app
- Check every delimiter style and invalid input
- Confirm the source selection is unchanged
- Paste a copied PNG and check its transparency
- Save, cancel and overwrite
- Invoke repeatedly and close windows
- Render with networking disconnected
- Check dark appearance, large formulas and keyboard accessibility
