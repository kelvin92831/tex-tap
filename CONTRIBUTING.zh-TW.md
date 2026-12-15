# 參與 TeXTap 開發

[English](CONTRIBUTING.md) | 繁體中文

感謝你對 TeXTap 的興趣。歡迎回報錯誤、回報 App 相容性、修正文件或提交程式碼。Issue 與 pull request 可以用英文或繁體中文撰寫。

## 開始之前

TeXTap 刻意保持精簡。所有變更都應維持以下特性：

- **離線。** 執行時不連網、不使用 CDN、沒有遙測。算繪器的 Content Security Policy 會封鎖連線，必須保持如此。
- **安全處理輸入。** 數學式文字以結構化參數傳給 JavaScript，絕不插入 HTML 或程式碼中。可能載入資源或注入標記的 TeX 套件維持停用；套件允許清單由 `scripts/validate.py` 檢查。
- **不破壞原內容。** 服務永遠不會取代使用者的選取內容（沒有 `NSReturnTypes`），只有 **Copy PNG** 會寫入剪貼簿。
- **固定版本的依賴。** MathJax 以未修改的原檔內建並以 checksum 驗證。更新它時必須一併更新 checksum、`THIRD_PARTY_NOTICES.md` 並重新測試。

較大的變更或新功能，請先開 issue 討論做法。

## 開發環境

需要 macOS 13 以上、Xcode 15 以上的 Mac。

```sh
python3 scripts/validate.py  # 資源、政策與 plist 檢查
swift test                  # 正規化與實際 WKWebView PNG 測試
bash scripts/build-app.sh   # 產生 dist/TeXTap.app（universal）
```

如果目前的開發者目錄是 Command Line Tools，請用 `DEVELOPER_DIR=/Applications/Xcode.app/Contents/Developer swift test` 執行測試，不要修改 `xcode-select`。選用的 Chromium 冒煙測試與手動測試清單請見 [docs/TESTING.zh-TW.md](docs/TESTING.zh-TW.md)。

### 在實際 App 中測試變更

服務會送到已註冊的 App，所以請用建置出的 bundle 測試：

1. 結束正在執行的 TeXTap，然後執行 `open dist/TeXTap.app`。
2. 在 TextEdit 選取數學式，選擇 **服務 → Render LaTeX**。
3. 測試完畢後結束 App，並取消註冊開發版本，避免它與你安裝的版本互相搶服務：

```sh
/System/Library/Frameworks/CoreServices.framework/Frameworks/LaunchServices.framework/Support/lsregister -u dist/TeXTap.app
```

如果服務沒有出現，請執行 `/System/Library/CoreServices/pbs -flush`。

### App 圖示

圖示由 `scripts/make-icon.swift` 繪製。修改腳本後執行 `swift scripts/make-icon.swift`，重新產生 `Assets/AppIcon.icns` 與 `Assets/AppIcon.png`。請將腳本與產生的檔案一起 commit。

## 文件

面向使用者的文件有英文與繁體中文兩個版本，每一組都必須保持同步：

| 英文 | 繁體中文 |
| --- | --- |
| `README.md` | `README.zh-TW.md` |
| `CONTRIBUTING.md` | `CONTRIBUTING.zh-TW.md` |
| `docs/TESTING.md` | `docs/TESTING.zh-TW.md` |

修改其中一份時，請在同一個 pull request 中修改對應的另一份。如果你無法撰寫其中一種語言，請在 pull request 中說明，維護者會協助翻譯。

## Pull request

- 每個 pull request 只處理一項變更。
- 開 pull request 前先執行 `python3 scripts/validate.py` 與 `swift test`。CI 會在每個 pull request 執行這兩項並建置 App。
- 說明你測試的 macOS 版本與 Mac 機型（Intel 或 Apple Silicon）。
- 介面變更請附上修改前後的截圖。
- 如果測試了新的項目（例如 macOS 13 或 Intel 實機），請更新 `docs/TESTING.md` 及其翻譯。

## 發布版本（維護者）

1. 在 `TeXTap-Info.plist` 設定 `CFBundleShortVersionString`，並將 `CFBundleVersion` 加一。
2. Commit 後建立並推送 tag：`git tag -a vX.Y.Z -m "TeXTap vX.Y.Z" && git push origin vX.Y.Z`。
3. CI 會確認 tag 與版本相符、建置 universal App，並發布附有 zip 與 SHA-256 checksum 的 GitHub Release。

## 回報安全問題

安全問題請不要開公開 issue，例如讓算繪器載入網路資源、從數學式文字執行程式碼，或寫入檔案的方法。請改用 repo 頁面上的 **Security → Report a vulnerability**。

## 授權

提交貢獻即表示你同意以 [MIT 授權](LICENSE) 釋出你的貢獻。
