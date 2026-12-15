import XCTest
import AppKit
@testable import TeXTap

final class FormulaTests: XCTestCase {
    func testDelimiters() throws {
        for source in ["x^2", "$x^2$", "$$x^2$$", "\\(x^2\\)", "\\[x^2\\]", " \n $ x^2 $ \n"] {
            XCTAssertEqual(try Formula.normalize(source), "x^2")
        }
        XCTAssertEqual(try Formula.normalize("x + \\$5"), "x + \\$5")
        XCTAssertEqual(try Formula.normalize("$x"), "$x")
        XCTAssertEqual(try Formula.normalize("$$$x$$$"), "$x$") // strip exactly once
    }
    func testLimits() {
        for source in ["", " \n", "$$", "\\[ \\]"] { XCTAssertThrowsError(try Formula.normalize(source)) }
        XCTAssertThrowsError(try Formula.normalize(String(repeating: "x", count: 16385)))
    }
}
final class RendererTests: XCTestCase {
    @MainActor func testPNGHasTransparentPaddingAndVisibleMath() async throws {
        _ = NSApplication.shared
        let renderer = Renderer()
        let data = try await renderer.render("\\[\\frac{a}{b} + \\sqrt{x}\\]")
        XCTAssertEqual(Array(data.prefix(8)), [137,80,78,71,13,10,26,10])
        let bitmap = try XCTUnwrap(NSBitmapImageRep(data: data))
        XCTAssertTrue(bitmap.hasAlpha)
        XCTAssertGreaterThan(bitmap.pixelsWide, 64)
        XCTAssertEqual(bitmap.colorAt(x: 0, y: 0)?.alphaComponent, 0)
        var foundInk = false
        for y in 0..<bitmap.pixelsHigh {
            for x in 0..<bitmap.pixelsWide {
                if let color = bitmap.colorAt(x: x, y: y), color.alphaComponent > 0.5 {
                    foundInk = true
                    XCTAssertLessThan(color.usingColorSpace(.deviceRGB)!.redComponent, 0.1)
                }
            }
        }
        XCTAssertTrue(foundInk)
    }
    @MainActor func testInvalidAndUnsafeInput() async {
        _ = NSApplication.shared
        for source in ["", "\\frac{", "\\unknowncommand{x}", "\\href{https://example.com}{x}", "\\require{html}", "\\begin{document}x\\end{document}"] {
            do { _ = try await Renderer().render(source); XCTFail("Expected rejection") }
            catch { /* Expected: no formula content in diagnostics. */ }
        }
    }
    @MainActor func testSourceIsPassedAsText() async throws {
        // Quotes and JavaScript-looking text stay TeX data.
        _ = NSApplication.shared
        let renderer = Renderer()
        _ = try await renderer.render("\\text{'; window.injected = true; '}")
        let value = try await renderer.webView.evaluateJavaScript("typeof window.injected")
        XCTAssertEqual(value as? String, "undefined")
    }
}
