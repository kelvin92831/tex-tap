import XCTest
@testable import TeXTap

final class CardLayoutTests: XCTestCase {
    // MARK: imageSize

    func testImageIsShownAtLogicalSize() {
        XCTAssertEqual(CardLayout.imageSize(pixels: CGSize(width: 296, height: 112)), CGSize(width: 148, height: 56))
    }
    func testWideImageScalesDownKeepingAspectRatio() {
        let size = CardLayout.imageSize(pixels: CGSize(width: 2560, height: 200))
        XCTAssertEqual(size.width, 640, accuracy: 0.001)
        XCTAssertEqual(size.height, 50, accuracy: 0.001)
    }
    func testTallImageScalesDownToMaxHeight() {
        let size = CardLayout.imageSize(pixels: CGSize(width: 400, height: 1600))
        XCTAssertEqual(size.height, 400, accuracy: 0.001)
        XCTAssertEqual(size.width, 100, accuracy: 0.001)
    }
    func testImageIsNeverScaledUp() {
        XCTAssertEqual(CardLayout.imageSize(pixels: CGSize(width: 20, height: 20), max: CGSize(width: 640, height: 400)), CGSize(width: 10, height: 10))
    }

    // MARK: frame (AppKit coordinates: origin bottom-left, y grows upward)

    let screen = CGRect(x: 0, y: 0, width: 1440, height: 900)
    let card = CGSize(width: 300, height: 120)

    func testCardSitsBelowAndRightOfPointer() {
        let frame = CardLayout.frame(cardSize: card, pointer: CGPoint(x: 500, y: 600), visibleFrame: screen)
        XCTAssertEqual(frame, CGRect(x: 508, y: 600 - 16 - 120, width: 300, height: 120))
    }
    func testCardFlipsAboveWhenNoRoomBelow() {
        let frame = CardLayout.frame(cardSize: card, pointer: CGPoint(x: 500, y: 100), visibleFrame: screen)
        XCTAssertEqual(frame.minY, 100 + 16)
        XCTAssertEqual(frame.minX, 508)
    }
    func testCardIsClampedAtRightEdge() {
        let frame = CardLayout.frame(cardSize: card, pointer: CGPoint(x: 1400, y: 600), visibleFrame: screen)
        XCTAssertEqual(frame.maxX, 1440 - 8)
    }
    func testCardIsClampedAtTopWhenFlippedNearTop() {
        // Tall card that fits neither below nor above: stays fully on screen.
        let tall = CGSize(width: 300, height: 800)
        let frame = CardLayout.frame(cardSize: tall, pointer: CGPoint(x: 500, y: 450), visibleFrame: screen)
        XCTAssertGreaterThanOrEqual(frame.minY, 8)
        XCTAssertLessThanOrEqual(frame.maxY, 900 - 8)
    }
    func testSecondaryScreenWithOffsetOrigin() {
        let left = CGRect(x: -1920, y: 200, width: 1920, height: 1080)
        let frame = CardLayout.frame(cardSize: card, pointer: CGPoint(x: -10, y: 900), visibleFrame: left)
        XCTAssertTrue(left.insetBy(dx: 8, dy: 8).contains(frame), "\(frame) should stay inside \(left)")
        XCTAssertEqual(frame.maxX, -8)
    }
    func testCardSizeHasMinimumWidthForButtons() {
        let size = CardLayout.cardSize(content: CGSize(width: 10, height: 10))
        XCTAssertGreaterThanOrEqual(size.width, CardLayout.minimumWidth)
    }
    func testCardSizeAddsPaddingAndButtonRow() {
        let size = CardLayout.cardSize(content: CGSize(width: 400, height: 100))
        XCTAssertEqual(size.width, 400 + 2 * CardLayout.platePadding + 2 * CardLayout.margin)
        XCTAssertEqual(size.height, 100 + 2 * CardLayout.platePadding + 2 * CardLayout.margin + CardLayout.spacing + CardLayout.buttonRowHeight)
    }
}
