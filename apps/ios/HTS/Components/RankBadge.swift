import HTSDesign
import HTSDomain
import SwiftUI

/// Rank mark on `surface-raised`: the letter, E to S (docs/decisions/0044).
struct RankBadge: View {
    let rank: Rank
    /// The small mark of the rank ladder on the Progresso page.
    var compact = false

    var body: some View {
        Text(verbatim: rank.id.rawValue)
            .font(.hts(compact ? .label : .data))
            .lineLimit(1).minimumScaleFactor(0.5)
            .padding(.horizontal, compact ? HTSSpacing.space1 / 2 : HTSSpacing.space1)
            .foregroundStyle(Color.hts.primary)
            .frame(width: compact ? 32 : 56, height: compact ? 32 : 56)
            .background(Color.hts.surfaceRaised, in: .circle)
            .accessibilityElement(children: .ignore)
            .accessibilityLabel(rank.label)
    }
}

extension Rank {
    /// "Rank B": ranks have no name, only the letter.
    var label: String { String(localized: "Rank \(id.rawValue)") }
}
