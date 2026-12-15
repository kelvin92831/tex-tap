import XCTest
import AppKit
@testable import TeXTap

@MainActor
final class FloatingCardTests: XCTestCase {
    private var pointer: CGPoint {
        let frame = NSScreen.main?.visibleFrame ?? NSRect(x: 0, y: 0, width: 1440, height: 900)
        return CGPoint(x: frame.midX, y: frame.midY)
    }

    private func waitUntil(_ condition: @escaping () -> Bool, timeout: TimeInterval = 15) async {
        let deadline = Date().addingTimeInterval(timeout)
        while !condition(), Date() < deadline { try? await Task.sleep(nanoseconds: 50_000_000) }
    }

    func testRenderedCardFitsImageAndEnablesActions() async {
        _ = NSApplication.shared
        let card = FloatingCard()
        card.present(source: "\\int_0^1 x^2\\,dx = \\frac{1}{3}", pointer: pointer, previousApp: nil)
        XCTAssertFalse(card.copyButton.isEnabled, "actions are disabled while rendering")
        await waitUntil { card.png != nil }
        XCTAssertNotNil(card.png)
        XCTAssertTrue(card.copyButton.isEnabled)
        XCTAssertTrue(card.saveButton.isEnabled)
        let image = try! XCTUnwrap(card.imageView.image)
        XCTAssertEqual(card.frame.size, CardLayout.cardSize(content: image.size))
        XCTAssertTrue(card.isVisible)
        XCTAssertFalse(card.canBecomeKey, "the card must never take keyboard focus")
        card.dismiss()
    }

    func testInvalidTeXShowsErrorAndDisablesActions() async {
        _ = NSApplication.shared
        let card = FloatingCard()
        card.present(source: "\\frac{1}{", pointer: pointer, previousApp: nil)
        await waitUntil { !card.message.isHidden }
        XCTAssertEqual(card.message.stringValue, FormulaError.render.localizedDescription)
        XCTAssertFalse(card.copyButton.isEnabled)
        XCTAssertFalse(card.saveButton.isEnabled)
        XCTAssertTrue(card.closeButton.isEnabled)
        card.dismiss()
    }

    func testCopyWritesPNGAndConfirms() async {
        _ = NSApplication.shared
        let card = FloatingCard()
        let pasteboard = NSPasteboard(name: NSPasteboard.Name("TeXTapTests-\(UUID().uuidString)"))
        defer { pasteboard.releaseGlobally() }
        card.pasteboard = pasteboard
        card.present(source: "x^2", pointer: pointer, previousApp: nil)
        await waitUntil { card.png != nil }
        card.copyButton.performClick(nil)
        XCTAssertEqual(pasteboard.data(forType: .png), card.png)
        XCTAssertEqual(card.copyButton.title, "Copied")
        XCTAssertFalse(card.isDismissed, "Copy keeps the card open")
        card.dismiss()
    }

    func testCloseButtonDismissesOnce() async {
        _ = NSApplication.shared
        let card = FloatingCard()
        var closed = 0
        card.onClose = { closed += 1 }
        card.present(source: "x", pointer: pointer, previousApp: nil)
        card.closeButton.performClick(nil)
        card.dismiss()
        XCTAssertEqual(closed, 1)
        XCTAssertTrue(card.isDismissed)
        XCTAssertFalse(card.isVisible)
    }

    func testEmptySelectionShowsMessage() async {
        _ = NSApplication.shared
        let card = FloatingCard()
        card.present(source: "  $$  ", pointer: pointer, previousApp: nil)
        await waitUntil { !card.message.isHidden }
        XCTAssertEqual(card.message.stringValue, FormulaError.empty.localizedDescription)
        card.dismiss()
    }
}
