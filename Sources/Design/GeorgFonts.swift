import CoreText
import Foundation

/// The georg-ds families this app draws with, bundled as TTF (OFL 1.1) and registered
/// for this process only, so nothing is installed on the reader's system. Only the
/// weights in use: each file is about 130 KB.
///
/// Registered explicitly rather than through `ATSApplicationFontsPath`: a missing or
/// renamed file then fails loudly here instead of SwiftUI silently falling back to
/// the system font.
enum GeorgFonts {

    /// Family names as CoreText reports them.
    static let text = "Geist"
    static let mono = "Geist Mono"

    /// The files `Resources/Fonts` must contain. Sources and versions: `CREDITS.md`.
    static let files = ["Geist-Regular", "Geist-Medium", "Geist-SemiBold", "GeistMono-Regular"]

    /// Registers every bundled font and returns the ones that could not be, by file
    /// name. Registering twice is harmless: CoreText reports it and nothing changes.
    @discardableResult
    static func register(from bundle: Bundle = .main) -> [String] {
        files.filter { name in
            guard let url = bundle.url(forResource: name, withExtension: "ttf") else { return true }
            var error: Unmanaged<CFError>?
            if CTFontManagerRegisterFontsForURL(url as CFURL, .process, &error) { return false }
            let code = error.map { CFErrorGetCode($0.takeRetainedValue()) }
            return code != CTFontManagerError.alreadyRegistered.rawValue
        }
    }
}
