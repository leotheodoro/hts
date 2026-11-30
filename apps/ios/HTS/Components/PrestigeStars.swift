import HTSDesign
import SwiftUI

/// Prestige laps beside the rank badge (docs/decisions/0041): "★", "★★", "★★★", then "★4", "★5"… Nothing with 0.
/// Bone, never blood: a star is not an alert or a record.
struct PrestigeStars: View {
    let count: Int
    var style: HTSTextStyle = .dataSm

    var body: some View {
        if let text = Self.text(count: count) {
            Text(verbatim: text).htsTextStyle(style).monospacedDigit().foregroundStyle(Color.hts.bone)
                .accessibilityLabel(Text("Prestígio \(count)"))
        }
    }

    static func text(count: Int) -> String? {
        switch count {
        case ..<1: nil
        case 1...3: String(repeating: "★", count: count)
        default: "★\(count)"
        }
    }
}
