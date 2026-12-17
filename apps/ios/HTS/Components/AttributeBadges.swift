import HTSDesign
import HTSDomain
import SwiftUI

/// The attributes a block or activity feeds, by name, as quiet text: "Força · Core".
struct AttributeBadges: View {
    let attributes: [Attribute]

    var body: some View {
        HStack(spacing: HTSSpacing.space1) {
            ForEach(Array(attributes.enumerated()), id: \.element) { index, attribute in
                if index > 0 { Text(verbatim: "·").accessibilityHidden(true) }
                Text(attribute.label)
            }
        }
        .htsTextStyle(.label)
        .foregroundStyle(Color.hts.tertiary)
    }
}

/// Block heading: "Round de Luta · 8 min · Resistência". An attribute with the block's own name is not repeated.
struct BlockLabel: View {
    let kind: BlockKind
    var minutes: Int?
    let attributes: [Attribute]

    private var others: [Attribute] { attributes.filter { $0.label != kind.label } }

    var body: some View {
        HStack(spacing: HTSSpacing.space1) {
            Text(kind.label)
            if let minutes { Text(verbatim: "· \(minutes) min") }
            if !others.isEmpty {
                Text(verbatim: "·").accessibilityHidden(true)
                AttributeBadges(attributes: others)
            }
        }
        .htsTextStyle(.label)
        .foregroundStyle(Color.hts.secondary)
    }
}
