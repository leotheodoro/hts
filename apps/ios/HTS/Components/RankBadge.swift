import HTSDesign
import HTSDomain
import SwiftUI

/// Rank mark on `surface-raised`. Marks of up to three characters ("SS+") fit it; Herói de Guerra, the top of the lap,
/// shows the `rank-hero` skull.
struct RankBadge: View {
    let rank: Rank
    /// The small mark of the rank ladder on the Progresso page.
    var compact = false

    var body: some View {
        mark
            .foregroundStyle(Color.hts.primary)
            .frame(width: compact ? 32 : 56, height: compact ? 32 : 56)
            .background(Color.hts.surfaceRaised, in: .circle)
            .accessibilityElement(children: .ignore)
            .accessibilityLabel(rank.id == .hero ? "Patente \(rank.name)" : "Patente \(rank.id.rawValue), \(rank.name)")
    }

    @ViewBuilder private var mark: some View {
        if rank.id == .hero {
            Image("rank-hero").renderingMode(.template).resizable().scaledToFit()
                .frame(width: compact ? 20 : 34, height: compact ? 20 : 34)
        } else {
            Text(verbatim: rank.id.rawValue)
                .font(.hts(compact ? .label : .data))
                .lineLimit(1).minimumScaleFactor(0.5)
                .padding(.horizontal, compact ? HTSSpacing.space1 / 2 : HTSSpacing.space1)
        }
    }
}
