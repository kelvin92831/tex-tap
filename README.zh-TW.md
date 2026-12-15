# TeXTap

[English](README.md) | 繁體中文

原生 macOS 13 以上的 App，透過 **服務 → Render LaTeX** 將選取的 LaTeX 數學式算繪成圖片。支援 Intel 與 Apple Silicon。原本選取的文字永遠不會被取代；只有按下 Copy PNG 時才會以產生的圖片取代剪貼簿內容。

<p align="center"><img src="docs/images/preview.png" width="420" alt="TeXTap 浮動卡片，顯示算繪後的高斯積分與 Copy、Save、關閉按鈕"></p>

## 安裝

1. 從 [Releases](../../releases/latest) 下載 `TeXTap-vX.Y.Z.zip` 並解壓縮。
2. **開啟前**先將 `TeXTap.app` 移到 `/Applications` 或 `~/Applications`。直接從「下載項目」啟動的 App 不會註冊服務。
3. 開啟 App。TeXTap 沒有使用付費的 Apple Developer ID 簽署，因此未經公證，macOS 會顯示無法驗證開發者。請選擇 **完成**，不要選 **丟到垃圾桶**。
4. 開啟 **系統設定 → 隱私權與安全性**，捲動到 **安全性**，按下 TeXTap 旁的 **強制打開**。輸入密碼確認後選擇 **打開**。這個步驟只需要做一次。

也可以只針對這個 App 移除下載隔離標記：

```sh
xattr -dr com.apple.quarantine /Applications/TeXTap.app
```

請勿全域停用 Gatekeeper。如需驗證下載檔，請將 `shasum -a 256 TeXTap-vX.Y.Z.zip` 的結果與 Release 附帶的 `.sha256` 檔比對。如果不想執行未簽署的程式，請改為從原始碼建置。

## 從原始碼建置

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

將 `dist/TeXTap.app` 移到 `/Applications` 或 `~/Applications`，然後啟動一次。建置結果是 universal、ad-hoc 簽署的 App。本機建置的 App 沒有下載隔離標記，因此不需要上述 Gatekeeper 步驟即可開啟。

本專案是 Swift Package，可用 `swift build` 建置，或直接以 Xcode 開啟 `Package.swift`。要產生含有服務註冊的 `.app`，請使用建置腳本；單純的 SwiftPM 執行檔不會註冊服務。

## 使用方式

1. 啟動 TeXTap 一次。首次啟動的對話框會說明服務設定方式；之後可從 **TeXTap → How to Use TeXTap** 再次開啟。
2. 開啟 **系統設定 → 鍵盤 → 鍵盤快速鍵 → 服務**，展開 **文字**，勾選 **Render LaTeX**。也可以在這裡指定快速鍵。
3. 在會把選取文字提供給 macOS 服務的 App 中，選取一段數學式，例如 `\frac{a}{b} + \sqrt{x}`。
4. 按右鍵選擇 **服務 → Render LaTeX**，或使用該 App 的 **服務** 選單。
5. 游標旁會出現一張小卡片顯示算繪結果。原本使用的 App 仍保持在前景，你可以繼續閱讀或輸入。選擇 **Copy** 將 PNG 放到剪貼簿，或選擇 **Save…** 儲存；點擊其他任何地方、切換 App 或按 **×** 即可關閉卡片。算繪另一個數學式時會取代目前的卡片。數學式顯示在白色底上讓黑色字清楚可讀；匯出的 PNG 為透明背景、2× 解析度，四周保留 16 個邏輯像素的留白。

可接受純數學式，以及外層包一組 `$…$`、`$$…$$`、`\(…\)` 或 `\[…\]`。前後空白會被去除，數學式以 display 樣式算繪。空白輸入或無效／不支援的 TeX 會顯示簡短錯誤訊息並停用匯出。超過 16,384 字元的輸入，以及任一邊超過 4096 邏輯像素的圖片會被拒絕。支援的套件有 base、AMS、newcommand 與未定義指令偵測。不支援完整文件、外部檔案、HTML 巨集、URL 巨集、動態載入套件或任意 LaTeX 套件。

服務能否使用取決於來源 App、選取內容的類型及其右鍵選單。有些 App 只在主選單提供服務，有些則完全不提供選取文字，所以並非所有 App 都能使用。不支援從 Finder 直接處理 `.tex` 檔。

如果找不到這個服務：確認 App 位於 Applications 且已啟動過，在鍵盤設定中啟用它，然後結束並重新開啟來源 App。必要時執行 `/System/Library/CoreServices/pbs -flush` 並登出再登入。避免同時保留多份 TeXTap，包括解壓縮後留在「下載項目」的那一份：macOS 可能挑任一份來提供服務，而留在「下載項目」中、帶有隔離標記的那份無法啟動。請刪除多餘的副本。

## 隱私與安全

算繪使用內建、固定版本的 MathJax 3.2.2 SVG 算繪器，執行於非持久性的 WKWebView 中。沒有 CDN、執行期網路依賴、遙測、數學式紀錄、外部工具執行，也不做完整 LaTeX 編譯。數學式內容以結構化 JavaScript 參數傳遞，絕不會成為 HTML 或可執行程式碼。嚴格的 Content Security Policy 封鎖網路連線與外部資源；導覽只接受載入本機檔案。可能載入資源或注入標記的 TeX 套件皆已停用。SVG 字形路徑在本機點陣化為 PNG。數學式內容只暫存在行程記憶體中；Save 只會把 PNG 寫到你選擇的位置。App 不保留任何歷史紀錄。

## 相容性

已在 Apple Silicon、macOS 27 上實測；CI 在 Intel、macOS 15 上建置並執行測試。尚未在 macOS 13 上測試，歡迎回報其他環境的使用結果。詳見 [docs/TESTING.zh-TW.md](docs/TESTING.zh-TW.md)。

## 開發

```sh
python3 scripts/validate.py  # 可攜的資源、政策與 plist 檢查
swift test                  # macOS：正規化與實際 WKWebView PNG 測試
bash scripts/build-app.sh   # macOS：universal bundle 與簽署檢查
```

App 圖示由 `scripts/make-icon.swift` 繪製；修改後執行 `swift scripts/make-icon.swift` 重新產生 `Assets/AppIcon.icns`。

GitHub Actions 會在每次 push 與 pull request 時執行這些檢查，並將 universal App 上傳為建置產物。選用的 Chromium 算繪器冒煙測試與完整測試狀態請見 [docs/TESTING.zh-TW.md](docs/TESTING.zh-TW.md)。想參與開發請見 [CONTRIBUTING.zh-TW.md](CONTRIBUTING.zh-TW.md)。

## 授權

App 程式碼採 MIT 授權；MathJax 另採 Apache 2.0 授權。詳見[第三方聲明](THIRD_PARTY_NOTICES.md)。
