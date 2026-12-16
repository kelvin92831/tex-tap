# 浮動卡片驗收清單

分支：`feature/floating-card`（2026-12-16 驗收全數通過，已合併至 `master`，發布為 v0.2.0）
設計：[2026-12-15-floating-card-design.md](2026-12-15-floating-card-design.md)

## 驗收前的環境狀態

為了讓服務改由新版本提供，隔夜測試時調整了 LaunchServices 註冊：

- **目前提供服務的是** `~/tex-tap/dist/TeXTap.app`（新版本，已在執行）。
- `/Applications/TeXTap.app`（v0.1.1）與 `~/Downloads/TeXTap.app`（v0.1.2，帶隔離標記）已**暫時取消註冊**，檔案本身沒有動。
- 螢幕上可能留著一個「未打開『TeXTap』」的 Gatekeeper 對話框（系統曾嘗試啟動 Downloads 那份）。請按 **完成**，不要按「丟到垃圾桶」。

驗收完要恢復原狀：

```sh
osascript -e 'quit app "TeXTap"'
LSR=/System/Library/Frameworks/CoreServices.framework/Frameworks/LaunchServices.framework/Support/lsregister
$LSR -u ~/tex-tap/dist/TeXTap.app
$LSR -f /Applications/TeXTap.app
/System/Library/CoreServices/pbs -flush
open /Applications/TeXTap.app
```

`~/Downloads/TeXTap.app` 建議直接刪除，避免之後又被系統挑去提供服務。

## 已自動驗證（不需再做）

- `swift test` 21 項通過（卡片位置與尺寸、錯誤狀態、Copy 寫入 PNG、關閉只觸發一次等）。
- 從 TextEdit 與 Dia 呼叫服務後，來源 App 仍在前景（TeXTap 已執行與冷啟動皆然）；macOS 會短暫啟用 TeXTap 約 0.1–0.3 秒後交還。
- 卡片出現在游標右下方；寬數學式縮小、短數學式不放大；深色模式外觀正常。
- 切換到其他 App 時卡片關閉；再次算繪會取代舊卡片（只有一張）。

## 需要你手動確認

在瀏覽器（Dia）中選取一段 LaTeX，例如 `\frac{a}{b} + \sqrt{x}`，右鍵 → 服務 → Render LaTeX：

1. [x] 卡片出現在游標附近，瀏覽器頁面沒有被切走。
2. [x] 若在可輸入的欄位中選取，關閉卡片後游標仍在原欄位，可直接繼續打字。
3. [x] 選單列是否有明顯閃動（TeXTap 短暫成為作用中 App）？可接受嗎？
4. [x] 按 **Copy**：按鈕變成「Copied」，卡片不關閉；到其他 App 貼上是透明背景 PNG。
5. [x] 按 **Save…**：出現儲存面板且不被卡片擋住；儲存後卡片關閉，焦點回到瀏覽器。取消也一樣回到瀏覽器。
6. [x] 點卡片以外的任何地方：卡片關閉。
7. [x] 按 **×**：卡片關閉。
8. [x] 卡片開著時再算繪一次：舊卡片消失，只剩新卡片。
9. [x] 選取無效的 LaTeX（例如 `\frac{1}{`）：卡片顯示錯誤，Copy/Save 為停用。
10. [x] 瀏覽器全螢幕時呼叫：卡片出現在全螢幕畫面上。
11. [x] 幕前調度（Stage Manager）開啟時：瀏覽器不會被換出舞台。
12. [x] 接近螢幕下緣或右緣時呼叫：卡片翻到游標上方或往內移，完整顯示。
13. [x] （若有外接螢幕）在副螢幕呼叫：卡片出現在該螢幕。

## 已知取捨

- **Esc 無法關閉卡片**：要接收按鍵就得搶走鍵盤焦點，或要求「輔助使用」權限，兩者都違背這次的目標。
- **macOS 會短暫啟用服務提供者**：這是系統行為，無法完全避免；TeXTap 在約 0.1–0.3 秒內把焦點交還。試過不顯示 Dock 圖示的 `.accessory` 模式，系統仍會啟用，而且交還焦點反而失效，所以維持一般 App。
- **以鍵盤快捷鍵呼叫時**，卡片位置跟著滑鼠，可能離選取文字較遠。

## 驗收通過後

1. 合併 `feature/floating-card` 到 `master` 並 push（CI 會跑測試）。
2. 將版本改為 0.2.0（`CFBundleShortVersionString`，`CFBundleVersion` 4），打 `v0.2.0` tag 發布。
