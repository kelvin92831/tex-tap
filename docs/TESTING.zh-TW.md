# 測試

[English](TESTING.md) | 繁體中文 · [回到 README](../README.zh-TW.md)

## 自動化檢查

```sh
python3 scripts/validate.py  # 可攜的資源、政策與 plist 檢查
swift test                  # macOS：正規化與實際 WKWebView PNG 測試
bash scripts/build-app.sh   # macOS：universal bundle 與簽署檢查
```

如果目前的開發者目錄是 Command Line Tools，請執行 `DEVELOPER_DIR=/Applications/Xcode.app/Contents/Developer swift test`（詳見 README）。

GitHub Actions 會在每次 push 與 pull request 時於 `macos-15-intel` 上執行以上三項，並將 universal App 上傳為 `TeXTap-universal` 建置產物。

## 算繪器冒煙測試（選用）

這個以 Chromium 執行的測試會直接跑內建的算繪器，不需要 macOS。它會檢查 PNG 輸出、透明留白、黑色像素、拒絕不支援的指令、結構化輸入隔離，以及沒有任何網路請求。

```sh
npm install --prefix /tmp/textap-check playwright@1.58.2
/tmp/textap-check/node_modules/.bin/playwright install chromium
NODE_PATH=/tmp/textap-check/node_modules node scripts/browser-test.cjs
```

這些只是開發工具，不是 App 的依賴。

## 測試狀態

| 項目 | 結果 |
| --- | --- |
| `validate.py` | 通過 |
| Universal 建置 | 通過：x86_64 + arm64、最低 macOS 13.0、`codesign --verify` 正常 |
| `swift test` | 在 Apple Silicon（macOS 27）通過；CI 在 Intel（macOS 15）通過 |
| 從 Release 安裝 | 以瀏覽器下載、移到 Applications、**強制打開**，流程與 README 說明一致 |
| 服務 | 安裝後已註冊；**Render LaTeX** 會開啟預覽 |
| 預覽 | 有效數學式正確算繪；無效輸入顯示錯誤並停用 Copy/Save |
| Copy PNG | 剪貼簿中的 PNG 為 2× 解析度、透明背景 |
| Save PNG | 正常 |
| 深色模式 | 預覽仍清楚可讀 |
| 選取內容不變 | 未宣告 `NSReturnTypes`，服務無法取代選取內容 |
| 離線 | 由 CSP（`connect-src 'none'`）與停用套件載入保證；尚未在斷網狀態下實測 |
| 首次啟動對話框開啟時呼叫服務 | 對話框會關閉、預覽正常開啟，App 不會卡住 |

手動 UI 檢查是在 Apple Silicon、macOS 27 上進行。

### 尚未測試

- macOS 13
- Intel 實機上的服務與預覽介面（Intel 目前只在 CI 跑自動化測試）
- 鍵盤無障礙操作
- 經公證的散布版本

連結器會警告 `libswiftCompatibilityPacks.a` 缺少 x86_64。x86_64 版本在 Rosetta 下運作正常，CI 在 Intel 上的測試也通過。

## 發布前手動檢查清單

在 macOS 13 與最新版 macOS、Intel 與 Apple Silicon 上：

- 安裝 App、啟用 **Render LaTeX**，並從 TextEdit 和另一個相容 App 呼叫
- 檢查所有分隔符號樣式與無效輸入
- 確認原本的選取內容沒有改變
- 貼上複製的 PNG 並檢查透明度
- 儲存、取消與覆寫
- 重複呼叫並關閉視窗
- 在斷網狀態下算繪
- 檢查深色模式、大型數學式與鍵盤無障礙操作
