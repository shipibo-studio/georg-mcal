import Testing

struct UntrustedTextTests {

    @Test func dropsWhatCouldReshapeARow() {
        #expect(UntrustedText.sanitized("Daily\n\u{202E}gnp.exe\u{200B}", maxLength: 40) == "Dailygnp.exe")
        #expect(UntrustedText.sanitized(" \n\t ", maxLength: 40) == nil)
        #expect(UntrustedText.sanitized("Reunión 1:1 🎉", maxLength: 40) == "Reunión 1:1 🎉")
        #expect(UntrustedText.sanitized("abcdef", maxLength: 3) == "abc")
    }
}
