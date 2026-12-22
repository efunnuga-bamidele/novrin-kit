import Foundation
import Testing
@testable import NovrinUI

@MainActor @Suite struct NumberFieldTests {
    @Test func readsBothDecimalSigns() {
        let german = Locale(identifier: "de_DE"), british = Locale(identifier: "en_GB")
        #expect(NumberField.parse("3,5", locale: german) == 3.5)
        #expect(NumberField.parse("3.5", locale: german) == 3.5)
        #expect(NumberField.parse(" 12 ", locale: british) == 12)
        for bad in ["", "abc", "1e5", "1,5", "nan"] { #expect(NumberField.parse(bad, locale: british) == nil, "\(bad)") }
        #expect(NumberField.format(1234.5, locale: german) == "1234,5")
    }
}
