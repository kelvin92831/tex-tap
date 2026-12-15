# TeXTap

[English](README.md) | 繁體中文

原生 macOS 13 以上的 App，透過 **服務 → Render LaTeX** 將選取的 LaTeX 數學式算繪成圖片。支援 Intel 與 Apple Silicon。原本選取的文字永遠不會被取代；只有按下 Copy PNG 時才會以產生的圖片取代剪貼簿內容。

## 建置與安裝

在已選用 Xcode 15 以上（或相容的 Command Line Tools）的 Mac 上：

```sh
swift test
bash scripts/build-app.sh
open dist
```

如果目前的開發者目錄是 Command Line Tools，`swift test` 會找不到 XCTest。請只讓這個指令指向 Xcode，不要全域修改 `xcode-select`（第一次使用前需先以 `sudo /Applications/Xcode.app/Contents/Developer/usr/bin/xcodebuild -license accept` 同意 Xcode 授權）：

```sh
DEVELOPER_DIR=/Applications/Xcode.app/Contents/Developer swift test
```

將 `dist/TeXTap.app` 移到 `/Applications` 或 `~/Applications`，然後啟動一次。建置結果是 universal、ad-hoc 簽署的 App，沒有經過公證（notarization），也不是 Developer ID 簽署；公開散布前必須完成簽署與公證。請勿全域停用 Gatekeeper。CI 產物僅供開發使用；本機安裝建議從原始碼自行建置。

本專案是 Swift Package，可用 `swift build` 建置，或直接以 Xcode 開啟 `Package.swift`。要產生含有服務註冊的 `.app`，請使用建置腳本；單純的 SwiftPM 執行檔不會註冊服務。

## 使用方式

1. 啟動 TeXTap 一次。首次啟動的對話框會說明服務設定方式；之後可從 **TeXTap → How to Use TeXTap** 再次開啟。
2. 開啟 **系統設定 → 鍵盤 → 鍵盤快速鍵 → 服務**，展開 **文字**，勾選 **Render LaTeX**。也可以在這裡指定快速鍵。
3. 在會把選取文字提供給 macOS 服務的 App 中，選取一段數學式，例如 `\frac{a}{b} + \sqrt{x}`。
4. 按右鍵選擇 **服務 → Render LaTeX**，或使用該 App 的 **服務** 選單。
5. 在原生預覽視窗中選擇 **Copy PNG**、**Save PNG…** 或 **Close**。預覽使用白色底讓黑色數學式清楚可讀；匯出的 PNG 為透明背景、2× 解析度，四周保留 16 個邏輯像素的留白。

可接受純數學式，以及外層包一組 `$…$`、`$$…$$`、`\(…\)` 或 `\[…\]`。前後空白會被去除，數學式以 display 樣式算繪。空白輸入或無效／不支援的 TeX 會顯示簡短錯誤訊息並停用匯出。超過 16,384 字元的輸入，以及任一邊超過 4096 邏輯像素的圖片會被拒絕。支援的套件有 base、AMS、newcommand 與未定義指令偵測。不支援完整文件、外部檔案、HTML 巨集、URL 巨集、動態載入套件或任意 LaTeX 套件。

服務能否使用取決於來源 App、選取內容的類型及其右鍵選單。有些 App 只在主選單提供服務，有些則完全不提供選取文字，所以並非所有 App 都能使用。不支援從 Finder 直接處理 `.tex` 檔。

如果找不到這個服務：確認 App 位於 Applications 且已啟動過，在鍵盤設定中啟用它，然後結束並重新開啟來源 App。必要時執行 `/System/Library/CoreServices/pbs -flush` 並登出再登入。避免同時安裝多份 TeXTap。

## 隱私與安全

算繪使用內建、固定版本的 MathJax 3.2.2 SVG 算繪器，執行於非持久性的 WKWebView 中。沒有 CDN、執行期網路依賴、遙測、數學式紀錄、外部工具執行，也不做完整 LaTeX 編譯。數學式內容以結構化 JavaScript 參數傳遞，絕不會成為 HTML 或可執行程式碼。嚴格的 Content Security Policy 封鎖網路連線與外部資源；導覽只接受載入本機檔案。可能載入資源或注入標記的 TeX 套件皆已停用。SVG 字形路徑在本機點陣化為 PNG。數學式內容只暫存在行程記憶體中；Save 只會把 PNG 寫到你選擇的位置。App 不保留任何歷史紀錄。

## 驗證

```sh
python3 scripts/validate.py  # 可攜的資源、政策與 plist 檢查
swift test                  # macOS：正規化與實際 WKWebView PNG 測試
bash scripts/build-app.sh   # macOS：universal bundle 與簽署檢查
```

另有選用的 Linux/Chromium 冒煙測試，直接執行內建的算繪器（而非 WebKit 替代品）：

```sh
npm install --prefix /tmp/textap-check playwright@1.58.2
/tmp/textap-check/node_modules/.bin/playwright install chromium
NODE_PATH=/tmp/textap-check/node_modules node scripts/browser-test.cjs
```

這些只是開發工具，不是 App 的依賴。冒煙測試會檢查 PNG 輸出、透明留白、黑色像素、拒絕不支援的指令、結構化輸入隔離，以及沒有任何網路請求。

GitHub Actions 會在 `macos-latest` 上執行 Python 與 macOS 檢查，並上傳 universal App。

### 測試狀態

本專案在 Linux/WSL 上撰寫。Linux 驗證已通過 Python 資源／政策／plist 檢查、JavaScript 與 shell 語法檢查，以及針對內建算繪器的 Chromium 冒煙測試。

2026-12-15 於實機測試（macOS 27.0.1、Apple Silicon）：

| 項目 | 結果 |
| --- | --- |
| `validate.py` | 通過 |
| Universal 建置 | 通過：x86_64 + arm64、最低 macOS 13.0、`codesign --verify` 正常 |
| `swift test` | 5/5 通過（正規化與實際 WKWebView PNG 測試） |
| x86_64 算繪 | 在 Rosetta 下通過 |
| 服務 | 安裝後已註冊；**Render LaTeX** 會開啟預覽 |
| 預覽 | 有效數學式正確算繪；無效輸入顯示錯誤並停用 Copy/Save |
| Copy PNG | 剪貼簿中的 PNG 為 2× 解析度、透明背景 |
| Save PNG | 正常 |
| 深色模式 | 預覽仍清楚可讀 |
| 選取內容不變 | 未宣告 `NSReturnTypes`，服務無法取代選取內容 |
| 離線 | 由 CSP（`connect-src 'none'`）與停用套件載入保證；尚未在斷網狀態下實測 |
| 首次啟動對話框開啟時呼叫服務 | 對話框會關閉、預覽正常開啟，App 不會卡住 |

尚未測試：Intel 實機、macOS 13、鍵盤無障礙操作，以及經公證的散布版本。連結器會警告 `libswiftCompatibilityPacks.a` 缺少 x86_64；x86_64 版本在 Rosetta 下運作正常，但仍需在 Intel 實機上確認。

App 程式碼採 MIT 授權；MathJax 另採 Apache 2.0 授權。詳見[第三方聲明](THIRD_PARTY_NOTICES.md)。
