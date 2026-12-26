import AppKit
import Testing

/// The bundled fonts load under the family names the views ask for. If a file goes
/// missing or a release renames a face, SwiftUI would fall back to the system font
/// without a word; this catches it instead.
struct GeorgFontsTests {

    private final class BundleToken {}

    @Test func everyBundledFontRegisters() {
        #expect(GeorgFonts.register(from: Bundle(for: BundleToken.self)).isEmpty)
    }

    /// AppKit weights: 5 regular, 6 medium, 8 semibold.
    @Test(arguments: [(GeorgFonts.text, Set([5, 6, 8])), (GeorgFonts.mono, Set([5]))])
    func familiesHaveTheWeightsTheViewsUse(_ family: String, _ needed: Set<Int>) throws {
        GeorgFonts.register(from: Bundle(for: BundleToken.self))
        let members = try #require(NSFontManager.shared.availableMembers(ofFontFamily: family))
        #expect(Set(members.compactMap { $0[2] as? Int }).isSuperset(of: needed))
    }

    @Test func registeringTwiceIsHarmless() {
        let bundle = Bundle(for: BundleToken.self)
        GeorgFonts.register(from: bundle)
        #expect(GeorgFonts.register(from: bundle).isEmpty)
    }
}
