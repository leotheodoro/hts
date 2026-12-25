import SwiftUI

/// Palette, type and base components on one screen, for the SwiftUI preview.
public struct DesignCatalog: View {
    public init() {}

    private let swatches: [(String, Color)] = [
        ("background", .hts.background), ("surface", .hts.surface), ("surface-raised", .hts.surfaceRaised),
        ("line", .hts.line), ("line-strong", .hts.lineStrong), ("track", .hts.track), ("primary", .hts.primary),
        ("text", .hts.text), ("rank-e", .hts.rankE), ("rank-d", .hts.rankD),
        ("rank-c", .hts.rankC), ("rank-b", .hts.rankB), ("rank-a", .hts.rankA), ("rank-s", .hts.rankS),
        ("secondary", .hts.secondary), ("tertiary", .hts.tertiary), ("danger", .hts.danger),
    ]

    public var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: HTSSpacing.space7) {
                LazyVGrid(
                    columns: [GridItem(.adaptive(minimum: 96), spacing: HTSSpacing.space3)],
                    spacing: HTSSpacing.space3
                ) {
                    ForEach(swatches, id: \.0) { name, color in
                        VStack(alignment: .leading, spacing: HTSSpacing.space1) {
                            RoundedRectangle.hts(HTSRadius.md).fill(color).frame(height: 44)
                                .overlay(
                                    RoundedRectangle.hts(HTSRadius.md)
                                        .strokeBorder(Color.hts.line, lineWidth: HTSStroke.hair))
                            Text(verbatim: name).htsTextStyle(.label).foregroundStyle(Color.hts.secondary)
                        }
                    }
                }
                ForEach(HTSTextStyle.all, id: \.name) { style in
                    Text(verbatim: "\(style.name) 62,5 kg").htsTextStyle(style).foregroundStyle(Color.hts.text)
                }
                HTSCard {
                    HStack(spacing: HTSSpacing.space4) {
                        HTSRing(value: 0.4) { Text(verbatim: "2").htsTextStyle(.data) }
                        Text(verbatim: "Trincheira").htsTextStyle(.uiSection)
                    }
                    .foregroundStyle(Color.hts.text)
                }
                HTSButton("Iniciar treino") {}
                HTSButton("Ver treino", kind: .ghost) {}
                HTSButton("Excluir treino", kind: .destructive) {}
            }
            .padding(HTSSpacing.space5)
        }
        .background(Color.hts.background)
    }
}

#Preview("Design system") {
    DesignCatalog().preferredColorScheme(.dark)
}
