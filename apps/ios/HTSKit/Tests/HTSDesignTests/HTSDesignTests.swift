import SwiftUI
import Testing

@testable import HTSDesign

@Suite struct TypographyTests {
    @Test func tokenWeightsMapToSystemWeights() {
        #expect(Font.weight(400) == .regular)
        #expect(Font.weight(500) == .medium)
        #expect(Font.weight(600) == .semibold)
        #expect(Font.weight(700) == .bold)
    }

    @Test(arguments: HTSTextStyle.all)
    func everyStyleFitsItsLine(style: HTSTextStyle) {
        #expect(style.lineHeight >= style.size)
    }
}
