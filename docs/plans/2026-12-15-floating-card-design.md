# Floating card: render LaTeX in place

Status: approved direction (2026-12-15); details in sections 2–3 decided during an overnight session for review.

## Problem

`PreviewController.show()` opens a normal titled window and calls `NSApp.activate(ignoringOtherApps: true)`. In a browser this pulls the user out of the page: TeXTap becomes the active app, the text field loses focus, and with Stage Manager the browser is swapped out of the stage.

## Decisions

| Question | Decision |
| --- | --- |
| Main goal | Read the rendered math in place, without leaving the source app |
| Position | Near the mouse pointer (Services do not provide the selection's screen rect; no Accessibility permission) |
| Dismissal | Popover-like: click outside or × closes; a new render replaces the current card |

## 1. Behaviour and architecture

After **Services → Render LaTeX**, a small card appears just below the mouse pointer and shows the rendered math. The source app stays active and keeps keyboard focus. The card has **Copy**, **Save…** and **×**.

- `FloatingCard` replaces `PreviewController`. It is an `NSPanel` with `[.nonactivatingPanel, .borderless]`, `canBecomeKey == false`, `level = .floating`, `collectionBehavior = [.fullScreenAuxiliary, .moveToActiveSpace, .transient]`, `hidesOnDeactivate = false`. It is shown with `orderFrontRegardless()`; the app is never activated to show it.
- Background: `NSVisualEffectView` (`.popover` material, 12 pt corner radius) so it follows light/dark appearance. The math sits on a white rounded plate because the exported PNG is black ink.
- The mouse location is captured when the service message arrives. Layout is a pure function (`CardLayout`) so it can be unit tested.
- `Renderer`, `Formula`, the security model and the PNG export are unchanged.

## 2. Interaction and edge cases

**Sizing.** The PNG is rendered at 2×; the card shows it at logical size (pixels ÷ 2), close to the size of body text. The image is scaled down proportionally to fit at most 640 × 400 pt, never up. The card is at least 240 pt wide so the buttons fit. While rendering, the card shows a small spinner at minimum size, then resizes when the image arrives, keeping its top edge anchored.

**Placement.** Top-left corner at the pointer, offset 8 pt right and 16 pt down. If the card does not fit below, it flips above the pointer. It is then clamped to the `visibleFrame` of the screen containing the pointer (8 pt margin). If the pointer is on no screen, use the main screen.

**Dismissal.**
- A global monitor for left/right/other mouse-down closes the card when the user clicks in another app. Global mouse monitors do not need Accessibility permission (only key monitors do).
- A local monitor closes it when the user clicks in another TeXTap window, and ignores clicks inside the card.
- Closes when another app is activated (for example Cmd-Tab) or the active Space changes.
- The × button closes it.
- Esc is not supported: catching it would require key focus (which would steal focus from the browser) or Accessibility permission.
- A new render closes the current card first. Only one card exists at a time.

**Copy.** Writes the PNG to the general pasteboard (unchanged) and shows "Copied" on the button for about 1.5 s. The card stays open.

**Save….** Saving needs a key window, so TeXTap activates only at this point and runs an `NSSavePanel` as a standalone panel. The card stays visible behind it. After the panel closes (saved or cancelled), the card closes and the app that was frontmost when the service was invoked is reactivated, returning the user to their page. Write errors show the existing "Could not save PNG" alert.

**Errors.** Empty, too long and invalid TeX show the existing messages in the card; Copy and Save are disabled, × stays enabled. The card uses the same placement rules.

**Rendering lifecycle.** Each card owns its `Renderer` and render `Task`. Closing a card cancels its task, and a late result for a closed card is ignored. (`Renderer.render` is not safe to call concurrently on one instance, so cards do not share one.)

**Launch and focus.**
- If the service launches TeXTap, it must not take focus. To be verified on hardware. If a cold launch of a `.regular` app activates it, switch to the `.accessory` activation policy while no TeXTap window is open.
- The first-run help dialog is unchanged: it shows only when the app is launched directly (no card appears within 0.8 s).
- **TeXTap → How to Use TeXTap** and **Quit** stay in the app menu.

**Not in scope (YAGNI).** Pinning or dragging cards, multiple cards, Esc, anchoring to the exact selection via Accessibility, dark-ink rendering, in-place replacement of the selection.

## 3. Testing and verification

**Unit tests (`swift test`).**
- `CardLayout.imageSize`: logical size, downscaling to 640 × 400, no upscaling, aspect ratio kept.
- `CardLayout.frame`: below the pointer; flip above near the bottom; clamped at the right and left edges; on a secondary screen with a non-zero origin; minimum width.
- Existing Formula and Renderer tests stay green.

**On-hardware checks (Screen Recording available, no Accessibility).**
- Invoke the service from a helper process and confirm `NSWorkspace.frontmostApplication` is unchanged before and after, for both a warm app and a cold launch.
- Screenshot the card: valid formula, wide formula, error state, light and dark appearance.
- Confirm the card's window is at the expected position relative to the pointer, and that only one card exists after a second invocation.

**Manual acceptance (needs real clicks).** Click outside closes; × closes; Copy shows "Copied" and pastes a transparent PNG; Save returns to the browser; the browser text field keeps its caret; full-screen Safari; Stage Manager.
