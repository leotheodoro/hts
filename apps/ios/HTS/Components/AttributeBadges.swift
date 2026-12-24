import HTSDesign
import HTSDomain
import SwiftUI

/// The attributes an activity feeds, by name, as quiet text: "Agilidade · Vitalidade".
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

/// The stimuli of a block, by name, as quiet text: "Força · Core".
struct StimulusBadges: View {
    let stimuli: [Stimulus]

    var body: some View {
        HStack(spacing: HTSSpacing.space1) {
            ForEach(Array(stimuli.enumerated()), id: \.element) { index, stimulus in
                if index > 0 { Text(verbatim: "·").accessibilityHidden(true) }
                Text(stimulus.label)
            }
        }
        .htsTextStyle(.label)
        .foregroundStyle(Color.hts.tertiary)
    }
}

/// Block heading: "Round de Luta · 8 min · Cardio". A stimulus with the block's own name is not repeated.
struct BlockLabel: View {
    let kind: BlockKind
    var minutes: Int?
    let stimuli: [Stimulus]

    private var others: [Stimulus] { stimuli.filter { $0.label != kind.label } }

    var body: some View {
        HStack(spacing: HTSSpacing.space1) {
            Text(kind.label)
            if let minutes { Text(verbatim: "· \(minutes) min") }
            if !others.isEmpty {
                Text(verbatim: "·").accessibilityHidden(true)
                StimulusBadges(stimuli: others)
            }
        }
        .htsTextStyle(.label)
        .foregroundStyle(Color.hts.secondary)
    }
}
