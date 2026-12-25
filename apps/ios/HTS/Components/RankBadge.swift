import HTSDesign
import HTSDomain
import SwiftUI

/// Rank mark in the colour of the rank: the letter, E to S (docs/decisions/0045, 0047).
struct RankBadge: View {
    let rank: Rank
    /// The small mark of the rank ladder on the Progresso page.
    var compact = false

    var body: some View {
        Text(verbatim: rank.id.rawValue)
            .font(.hts(compact ? .label : .data))
            .lineLimit(1).minimumScaleFactor(0.5)
            .padding(.horizontal, compact ? HTSSpacing.space1 / 2 : HTSSpacing.space1)
            .foregroundStyle(rank.id.color)
            .frame(width: compact ? 32 : 56, height: compact ? 32 : 56)
            .background(rank.id.color.opacity(HTSOpacity.rankFill), in: .circle)
            .overlay(Circle().strokeBorder(rank.id.color, lineWidth: HTSStroke.hair))
            .accessibilityElement(children: .ignore)
            .accessibilityLabel(rank.label)
    }
}

extension RankID {
    /// Grey at E to yellow at S. Only the rank mark uses it; the letter is always there too.
    var color: Color {
        switch self {
        case .e: Color.hts.rankE
        case .d: Color.hts.rankD
        case .c: Color.hts.rankC
        case .b: Color.hts.rankB
        case .a: Color.hts.rankA
        case .s: Color.hts.rankS
        }
    }
}

extension Rank {
    /// "Rank B": ranks have no name, only the letter.
    var label: String { String(localized: "Rank \(id.rawValue)") }
}
