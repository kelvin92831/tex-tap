import Foundation

enum Formula {
    static func normalize(_ source: String) throws -> String {
        var text = source.trimmingCharacters(in: .whitespacesAndNewlines)
        guard text.count <= 16_384 else { throw FormulaError.tooLong }
        for (start, end) in [("$$", "$$"), ("\\[", "\\]"), ("\\(", "\\)"), ("$", "$")] {
            if text.hasPrefix(start), text.hasSuffix(end), text.count >= start.count + end.count {
                text = String(text.dropFirst(start.count).dropLast(end.count)).trimmingCharacters(in: .whitespacesAndNewlines)
                break
            }
        }
        guard !text.isEmpty else { throw FormulaError.empty }
        return text
    }
}
enum FormulaError: LocalizedError {
    case empty, tooLong, render
    var errorDescription: String? {
        switch self {
        case .empty: return "Select a LaTeX math formula first."
        case .tooLong: return "This selection is too long. Select a math fragment under 16,384 characters."
        case .render: return "Unable to render this math fragment. Check the TeX syntax and supported commands."
        }
    }
}
