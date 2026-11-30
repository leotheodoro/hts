import HTSDesign
import HTSDomain
import SwiftUI

/// Rank shield: mark on `rank-fill`, `khaki` for E to B, `bone` from A up (design system, Patentes). Marks of up to
/// three characters ("SS+") fit the shield; Herói de Guerra, the top of the lap, shows the `rank-hero` skull.
struct RankBadge: View {
    let rank: Rank
    /// The small shield of the rank ladder on the Progresso page.
    var compact = false

    var body: some View {
        mark
            .foregroundStyle(color)
            .frame(width: compact ? 32 : 56, height: compact ? 32 : 56)
            .background(Color.hts.rankFill, in: NotchShape(cut: HTSNotch.sm))
            .overlay(NotchShape(cut: HTSNotch.sm).strokeBorder(color, lineWidth: HTSStroke.hair))
            .accessibilityElement(children: .ignore)
            .accessibilityLabel(rank.id == .hero ? "Patente \(rank.name)" : "Patente \(rank.id.rawValue), \(rank.name)")
    }

    @ViewBuilder private var mark: some View {
        if rank.id == .hero {
            Image("rank-hero").renderingMode(.template).resizable().scaledToFit()
                .frame(width: compact ? 20 : 34, height: compact ? 20 : 34)
        } else {
            // The piece-title font without its 34 pt line and tracking: a lone capital in the font's natural line
            // box has its caps centered, while the shorter line trims only the bottom and pushes it down (#193).
            Text(verbatim: rank.id.rawValue)
                .font(.hts(compact ? .pieceSub : .pieceTitle))
                .lineLimit(1).minimumScaleFactor(0.5)
                .padding(.horizontal, compact ? HTSSpacing.space1 / 2 : HTSSpacing.space1)
        }
    }

    private var color: Color {
        switch rank.id {
        case .a, .s, .sPlus, .ss, .ssPlus, .hero: Color.hts.bone
        default: Color.hts.khaki
        }
    }
}
