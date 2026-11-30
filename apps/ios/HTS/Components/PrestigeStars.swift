import HTSDesign
import SwiftUI

/// Prestige laps beside the rank badge (docs/decisions/0041): one to three stars, then a star and the number ("★4", "★5"…) Nothing with 0.
/// Bone, never blood: a star is not an alert or a record.
struct PrestigeStars: View {
    let count: Int
    var style: HTSTextStyle = .dataSm

    var body: some View {
        if let layout = Self.layout(count: count) {
            Self.content(layout).htsTextStyle(style).monospacedDigit().foregroundStyle(Color.hts.bone)
                .accessibilityLabel(Text("Prestígio \(count)"))
        }
    }

    /// What is drawn: how many stars and, from the fourth lap, the number after one star. Nil with 0.
    static func layout(count: Int) -> (stars: Int, number: Int?)? {
        switch count {
        case ..<1: nil
        case 1...3: (count, nil)
        default: (1, count)
        }
    }

    /// The star is an SF Symbol: no bundled font has "★", and the system fallback glyph is too small.
    private static func content(_ layout: (stars: Int, number: Int?)) -> Text {
        let stars = (0..<layout.stars).reduce(Text(verbatim: "")) { acc, _ in acc + Text(Image(systemName: "star.fill"))
        }
        guard let number = layout.number else { return stars }
        return stars + Text(verbatim: "\(number)")
    }
}
