import CoreGraphics

/// Pure geometry for the floating card, in AppKit screen coordinates (origin bottom-left).
enum CardLayout {
    static let margin: CGFloat = 10          // card edge to plate and button row
    static let platePadding: CGFloat = 12    // white plate edge to image
    static let spacing: CGFloat = 8          // plate to button row
    static let buttonRowHeight: CGFloat = 24
    static let minimumWidth: CGFloat = 260
    static let maximumImage = CGSize(width: 640, height: 400)
    static let pointerOffset = CGSize(width: 8, height: 16)
    static let screenInset: CGFloat = 8

    /// The rendered PNG is 2×: show it at logical size, scaled down (never up) to fit `max`.
    static func imageSize(pixels: CGSize, max: CGSize = maximumImage) -> CGSize {
        let logical = CGSize(width: pixels.width / 2, height: pixels.height / 2)
        guard logical.width > 0, logical.height > 0 else { return .zero }
        let scale = min(1, max.width / logical.width, max.height / logical.height)
        return CGSize(width: logical.width * scale, height: logical.height * scale)
    }

    /// Card size around content of the given size (image, spinner or error text).
    static func cardSize(content: CGSize) -> CGSize {
        let width = content.width + 2 * platePadding + 2 * margin
        let height = content.height + 2 * platePadding + 2 * margin + spacing + buttonRowHeight
        return CGSize(width: Swift.max(width, minimumWidth), height: height)
    }

    /// Below-right of the pointer; above it if there is no room below; then kept on screen.
    static func frame(cardSize: CGSize, pointer: CGPoint, visibleFrame: CGRect) -> CGRect {
        let bounds = visibleFrame.insetBy(dx: screenInset, dy: screenInset)
        var origin = CGPoint(x: pointer.x + pointerOffset.width, y: pointer.y - pointerOffset.height - cardSize.height)
        if origin.y < bounds.minY {
            let above = pointer.y + pointerOffset.height
            if above + cardSize.height <= bounds.maxY { origin.y = above }
        }
        origin.x = clamp(origin.x, bounds.minX, bounds.maxX - cardSize.width)
        origin.y = clamp(origin.y, bounds.minY, bounds.maxY - cardSize.height)
        return CGRect(origin: origin, size: cardSize)
    }

    private static func clamp(_ value: CGFloat, _ low: CGFloat, _ high: CGFloat) -> CGFloat {
        // Only a card larger than the screen hits high < low; keep its origin on screen.
        high < low ? low : Swift.min(Swift.max(value, low), high)
    }
}
