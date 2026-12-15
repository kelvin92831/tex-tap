// Draws the TeXTap app icon and writes Assets/AppIcon.icns.
// Usage: swift scripts/make-icon.swift   (macOS; uses the system STIX Two fonts)
import AppKit

let root = URL(fileURLWithPath: #filePath).deletingLastPathComponent().deletingLastPathComponent()
let iconset = FileManager.default.temporaryDirectory.appendingPathComponent("TeXTap-\(getpid()).iconset")

// Drawn on Apple's 1024-point macOS icon grid: an 824-point rounded rectangle inset by 100.
func drawIcon(in ctx: CGContext) {
    let body = CGRect(x: 100, y: 100, width: 824, height: 824)
    let shape = CGPath(roundedRect: body, cornerWidth: 185, cornerHeight: 185, transform: nil)

    ctx.saveGState()
    ctx.setShadow(offset: CGSize(width: 0, height: -10), blur: 24, color: NSColor.black.withAlphaComponent(0.25).cgColor)
    ctx.addPath(shape); ctx.setFillColor(.white); ctx.fillPath()
    ctx.restoreGState()

    ctx.saveGState()
    ctx.addPath(shape); ctx.clip()
    // Paper
    let paper = CGGradient(colorsSpace: CGColorSpace(name: CGColorSpace.sRGB), colors: [
        CGColor(srgbRed: 1, green: 1, blue: 1, alpha: 1),
        CGColor(srgbRed: 0.925, green: 0.937, blue: 0.957, alpha: 1)] as CFArray, locations: [0, 1])!
    ctx.drawLinearGradient(paper, start: CGPoint(x: 0, y: 924), end: CGPoint(x: 0, y: 100), options: [])
    // Text-selection highlight
    ctx.addPath(CGPath(roundedRect: CGRect(x: 200, y: 292, width: 624, height: 440), cornerWidth: 30, cornerHeight: 30, transform: nil))
    ctx.setFillColor(CGColor(srgbRed: 0.62, green: 0.77, blue: 1.0, alpha: 1)); ctx.fillPath()
    // Math: an integral sign and an italic x
    drawGlyphs("\u{222B}", font: "STIXTwoMath-Regular", size: 600, center: CGPoint(x: 392, y: 512), in: ctx)
    drawGlyphs("x", font: "STIXTwoText-Italic", size: 330, center: CGPoint(x: 648, y: 478), in: ctx)
    ctx.restoreGState()

    // Hairline edge so the white icon does not dissolve into light backgrounds
    ctx.addPath(shape); ctx.setStrokeColor(NSColor.black.withAlphaComponent(0.08).cgColor); ctx.setLineWidth(4); ctx.strokePath()
}

func drawGlyphs(_ text: String, font name: String, size: CGFloat, center: CGPoint, in ctx: CGContext) {
    guard let font = NSFont(name: name, size: size) else { fatalError("Missing font \(name)") }
    let line = CTLineCreateWithAttributedString(NSAttributedString(string: text, attributes: [.font: font, .foregroundColor: NSColor.black]))
    let bounds = CTLineGetBoundsWithOptions(line, .useGlyphPathBounds)
    ctx.textPosition = CGPoint(x: center.x - bounds.midX, y: center.y - bounds.midY)
    CTLineDraw(line, ctx)
}

func render(pixels: Int) -> Data {
    let ctx = CGContext(data: nil, width: pixels, height: pixels, bitsPerComponent: 8, bytesPerRow: 0,
                        space: CGColorSpace(name: CGColorSpace.sRGB)!, bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)!
    ctx.interpolationQuality = .high
    ctx.scaleBy(x: CGFloat(pixels) / 1024, y: CGFloat(pixels) / 1024)
    drawIcon(in: ctx)
    return NSBitmapImageRep(cgImage: ctx.makeImage()!).representation(using: .png, properties: [:])!
}

try FileManager.default.createDirectory(at: iconset, withIntermediateDirectories: true)
for points in [16, 32, 128, 256, 512] {
    try render(pixels: points).write(to: iconset.appendingPathComponent("icon_\(points)x\(points).png"))
    try render(pixels: points * 2).write(to: iconset.appendingPathComponent("icon_\(points)x\(points)@2x.png"))
}
let assets = root.appendingPathComponent("Assets")
try FileManager.default.createDirectory(at: assets, withIntermediateDirectories: true)
try render(pixels: 1024).write(to: assets.appendingPathComponent("AppIcon.png"))
let iconutil = Process()
iconutil.executableURL = URL(fileURLWithPath: "/usr/bin/iconutil")
iconutil.arguments = ["-c", "icns", iconset.path, "-o", assets.appendingPathComponent("AppIcon.icns").path]
try iconutil.run(); iconutil.waitUntilExit()
try? FileManager.default.removeItem(at: iconset)
guard iconutil.terminationStatus == 0 else { fatalError("iconutil failed") }
print("Wrote Assets/AppIcon.icns and Assets/AppIcon.png")
