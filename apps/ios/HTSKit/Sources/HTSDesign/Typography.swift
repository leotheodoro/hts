import SwiftUI

extension Font {
    /// San Francisco at the token's size and weight. Digits are always tabular.
    public static func hts(_ style: HTSTextStyle) -> Font {
        .system(size: style.size, weight: weight(style.weight)).monospacedDigit()
    }

    static func weight(_ value: Int) -> Font.Weight {
        switch value {
        case ..<450: .regular
        case ..<550: .medium
        case ..<650: .semibold
        default: .bold
        }
    }
}

extension View {
    /// Applies the full text style: font, tracking and line height.
    public func htsTextStyle(_ style: HTSTextStyle) -> some View {
        font(.hts(style))
            .tracking(style.tracking)
            .lineHeight(.exact(points: style.lineHeight))
    }
}
