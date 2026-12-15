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
| `swift test` | 21 項測試（版面、浮動卡片、數學式、算繪器）在 Apple Silicon（macOS 27）通過；CI 在 Intel（macOS 15）通過至 v0.1.2 |
| 從 Release 安裝 | 以瀏覽器下載、移到 Applications、**強制打開**，流程與 README 說明一致 |
| 服務 | 安裝後已註冊；**Render LaTeX** 會顯示浮動卡片 |
| 浮動卡片 | 出現在游標右方 8 pt、下方 16 pt；有效、寬與短的數學式皆完整顯示；無效與空白輸入顯示錯誤並停用 Copy/Save |
| 來源 App 保持焦點 | 服務執行後，TextEdit 與 Dia 瀏覽器仍在前景，TeXTap 已在執行或冷啟動皆然。macOS 會短暫啟用 TeXTap（約 0.1–0.3 秒）後交還焦點 |
| 關閉 | 其他 App 變成作用中時關閉；再次算繪會取代卡片。點擊外部與 × 按鈕需手動確認 |
| Copy PNG | Copy 會寫入 PNG 並顯示「Copied」（自動化測試）。剪貼簿中的 PNG 為 2× 解析度、透明背景（以 v0.1.x 確認） |
| Save PNG | v0.1.x 正常；從浮動卡片儲存需手動確認 |
| 深色模式 | 卡片使用深色材質；數學式維持在白色底上，清楚可讀 |
| 選取內容不變 | 未宣告 `NSReturnTypes`，服務無法取代選取內容 |
| 離線 | 由 CSP（`connect-src 'none'`）與停用套件載入保證；尚未在斷網狀態下實測 |
| 首次啟動對話框開啟時呼叫服務 | v0.1.x：對話框會關閉、預覽正常開啟，App 不會卡住 |

手動 UI 檢查是在 Apple Silicon、macOS 27 上進行。

### 尚未測試

- macOS 13
- Intel 實機上的服務與預覽介面（Intel 目前只在 CI 跑自動化測試）
- 鍵盤無障礙操作
- 浮動卡片：點擊外部、× 按鈕、Save、全螢幕 App、幕前調度與多螢幕（需實際點擊）
- 經公證的散布版本

連結器會警告 `libswiftCompatibilityPacks.a` 缺少 x86_64。x86_64 版本在 Rosetta 下運作正常，CI 在 Intel 上的測試也通過。

## 發布前手動檢查清單

在 macOS 13 與最新版 macOS、Intel 與 Apple Silicon 上：

- 安裝 App、啟用 **Render LaTeX**，並從 TextEdit 和另一個相容 App 呼叫
- 檢查所有分隔符號樣式與無效輸入
- 確認原本的選取內容沒有改變
- 貼上複製的 PNG 並檢查透明度
- 儲存、取消與覆寫
- 重複呼叫：新卡片會取代舊卡片；點擊外部、切換 App 與按 × 皆可關閉
- 確認來源 App 保持焦點（文字欄位的游標仍在），TeXTap 已在執行與冷啟動皆需確認
- 從卡片儲存，並確認焦點回到來源 App
- 在斷網狀態下算繪
- 檢查深色模式、大型數學式與鍵盤無障礙操作
