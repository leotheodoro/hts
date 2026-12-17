import HTSDesign
import HTSDomain
import SwiftUI

/// The account photo in a circle, or the initials when there is none (#143).
struct AvatarView: View {
    let url: URL?
    let name: String
    var size: CGFloat = 96

    var body: some View {
        let shape = Circle()
        ZStack {
            shape.fill(Color.hts.surfaceRaised)
            initials
            if let url {
                AsyncImage(url: url) { phase in
                    if let image = phase.image {
                        image.resizable().scaledToFill()
                    }
                }
            }
        }
        .frame(width: size, height: size)
        .clipShape(shape)
        .accessibilityElement()
        .accessibilityLabel("Foto de \(name)")
    }

    private var initials: some View {
        Text(verbatim: Initials.of(name))
            .htsTextStyle(.uiTitle)
            .foregroundStyle(Color.hts.primary)
            .minimumScaleFactor(0.5)
    }
}
