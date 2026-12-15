# Floating card: implementation plan

Design: [2026-12-15-floating-card-design.md](2026-12-15-floating-card-design.md). Branch: `feature/floating-card`.

Run tests with `DEVELOPER_DIR=/Applications/Xcode.app/Contents/Developer swift test` on this Mac.

## Task 1: `CardLayout` (pure, test first)

File `Sources/TeXTap/CardLayout.swift`, tests in `Tests/TeXTapTests/CardLayoutTests.swift`.

- `static func imageSize(pixels: CGSize, max: CGSize = 640×400) -> CGSize`: pixels ÷ 2, scaled down proportionally to fit `max`, never up.
- `static func frame(cardSize: CGSize, pointer: CGPoint, visibleFrame: CGRect) -> CGRect` (AppKit coordinates, origin bottom-left): top-left at pointer + (8, −16); flip above (bottom at pointer.y + 16) if it does not fit below; clamp into `visibleFrame` inset by 8.
- Write failing tests, then implement until green.

## Task 2: `FloatingCard`

File `Sources/TeXTap/FloatingCard.swift`.

- `NSPanel` subclass: non-activating, borderless, `canBecomeKey`/`canBecomeMain` false, floating level, full-screen auxiliary, transparent background with an `NSVisualEffectView` (popover material, rounded 12 pt).
- Content: white plate with `NSImageView` (or spinner / error label), bottom row with Copy, Save…, ×.
- `present(source:pointer:previousApp:)`: show at minimum size via `CardLayout.frame`, start render task, resize to fit on completion keeping the top edge.
- Dismissal monitors (global + local mouse-down, app activation, space change), all removed in `close()`.
- Copy feedback; Save via standalone `NSSavePanel`, then close and reactivate `previousApp`.

## Task 3: Wire into `AppDelegate`

- Keep one `FloatingCard?`; a new service call closes the old card first.
- Capture `NSEvent.mouseLocation` and `NSWorkspace.shared.frontmostApplication` at service time.
- Remove `PreviewController`. Keep the first-run help logic (skip help if a card was shown).

## Task 4: Verify focus and appearance on hardware

- Helper that records the frontmost app, invokes the service, and records it again (warm and cold launch).
- Screenshots: valid, wide, error, light, dark. Card position vs pointer. Second invocation replaces the card.
- If a cold launch steals focus, switch to `.accessory` activation policy while no window is open, and re-verify.

## Task 5: Docs

- README and README.zh-TW: How to use step 5, screenshot.
- docs/TESTING and TESTING.zh-TW: status rows for the card, manual checklist.
- Acceptance checklist for the maintainer: `docs/plans/2026-12-15-floating-card-acceptance.md`.
