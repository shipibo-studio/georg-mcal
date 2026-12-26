import Foundation

/// Text that came from another program — a link, Georg's provenance file — made safe to
/// put on screen.
enum UntrustedText {

    /// Combining marks allowed on one base character. Real text needs one or two; a
    /// hundred stacked on a letter draw a smear across the row.
    static let maxMarksPerCharacter = 2

    /// No control or format characters — line breaks, bidi overrides, zero-width
    /// joiners — which could reshape or disguise what a row says, no stacks of
    /// combining marks, trimmed, and at most `maxLength` scalars. Counted in scalars,
    /// not characters: one character can carry any number of marks.
    static func sanitized(_ text: String, maxLength: Int) -> String? {
        var kept = String.UnicodeScalarView()
        var marks = 0
        for scalar in text.unicodeScalars {
            switch scalar.properties.generalCategory {
            case .control, .format, .lineSeparator, .paragraphSeparator,
                 .privateUse, .surrogate, .unassigned:
                continue
            case .nonspacingMark, .enclosingMark, .spacingMark:
                marks += 1
                if marks > maxMarksPerCharacter { continue }
            default:
                marks = 0
            }
            kept.append(scalar)
        }
        let clean = String(kept).trimmingCharacters(in: .whitespaces)
        guard !clean.isEmpty else { return nil }
        return String(String.UnicodeScalarView(clean.unicodeScalars.prefix(maxLength)))
    }
}
