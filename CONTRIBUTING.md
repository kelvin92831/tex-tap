# Contributing to TeXTap

English | [繁體中文](CONTRIBUTING.zh-TW.md)

Thanks for your interest in TeXTap. Bug reports, app compatibility reports, documentation fixes and code changes are all welcome. Issues and pull requests may be written in English or Traditional Chinese.

## Before you start

TeXTap is deliberately small. Changes should keep these properties:

- **Offline.** No network access at runtime, no CDN, no telemetry. The renderer's Content Security Policy blocks connections and must stay that way.
- **Safe input handling.** Formula text is passed to JavaScript as a structured argument, never interpolated into HTML or script. TeX packages that can load resources or inject markup stay disabled; the package allowlist is checked by `scripts/validate.py`.
- **Non-destructive.** The service never replaces the user's selection (no `NSReturnTypes`), and only **Copy PNG** writes to the clipboard.
- **Pinned dependencies.** MathJax is vendored unmodified and verified by checksum. Updating it means updating the checksum, `THIRD_PARTY_NOTICES.md` and testing again.

For larger changes or new features, please open an issue first so we can agree on the approach.

## Development setup

You need a Mac with macOS 13 or later and Xcode 15 or later.

```sh
python3 scripts/validate.py  # asset, policy and plist checks
swift test                  # normalization and real WKWebView PNG tests
bash scripts/build-app.sh   # universal app in dist/TeXTap.app
```

If Command Line Tools are your active developer directory, run the tests with `DEVELOPER_DIR=/Applications/Xcode.app/Contents/Developer swift test` instead of changing `xcode-select`. See [docs/TESTING.md](docs/TESTING.md) for the optional Chromium smoke test and the manual test checklist.

### Trying a change in the real app

Services are delivered to the registered app, so test with the built bundle:

1. Quit any running TeXTap, then `open dist/TeXTap.app`.
2. Select a formula in TextEdit and choose **Services → Render LaTeX**.
3. When you are done, quit it and unregister the development copy so it does not compete with your installed one:

```sh
/System/Library/Frameworks/CoreServices.framework/Frameworks/LaunchServices.framework/Support/lsregister -u dist/TeXTap.app
```

If the service does not appear, run `/System/Library/CoreServices/pbs -flush`.

### App icon

The icon is drawn by `scripts/make-icon.swift`. Edit the script, then run `swift scripts/make-icon.swift` to regenerate `Assets/AppIcon.icns` and `Assets/AppIcon.png`. Commit the script and the generated files together.

## Documentation

User-facing docs exist in English and Traditional Chinese, and each pair must stay in sync:

| English | Traditional Chinese |
| --- | --- |
| `README.md` | `README.zh-TW.md` |
| `CONTRIBUTING.md` | `CONTRIBUTING.zh-TW.md` |
| `docs/TESTING.md` | `docs/TESTING.zh-TW.md` |

When you change one file, change its counterpart in the same pull request. If you cannot write one of the languages, say so in the pull request and a maintainer will translate it.

## Pull requests

- Keep each pull request focused on one change.
- Run `python3 scripts/validate.py` and `swift test` before opening it. CI runs both plus the app build on every pull request.
- Say which macOS version and Mac (Intel or Apple Silicon) you tested on.
- For UI changes, include a before and after screenshot.
- Update `docs/TESTING.md` (and its translation) if you tested something new, such as macOS 13 or Intel hardware.

## Releases (maintainers)

1. Set `CFBundleShortVersionString` and increment `CFBundleVersion` in `TeXTap-Info.plist`.
2. Commit, then tag and push: `git tag -a vX.Y.Z -m "TeXTap vX.Y.Z" && git push origin vX.Y.Z`.
3. CI checks that the tag matches the version, builds the universal app, and publishes a GitHub Release with the zip and its SHA-256 checksum.

## Reporting security issues

Please do not open a public issue for a security problem, such as a way to make the renderer load network resources, run script from formula text, or write files. Use **Security → Report a vulnerability** on the repository page instead.

## License

By contributing, you agree that your contributions are licensed under the [MIT License](LICENSE).
