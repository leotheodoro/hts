import SwiftUI

extension Shape where Self == RoundedRectangle {
    /// The app's corner: a continuous curve with a token radius (docs/decisions/0043).
    public static func hts(_ radius: CGFloat) -> RoundedRectangle {
        RoundedRectangle(cornerRadius: radius, style: .continuous)
    }
}

/// Rounded surface with a hairline border. No shadow, no gradient.
public struct HTSCard<Content: View>: View {
    private let border: Color
    private let background: Color
    private let vertical: CGFloat
    private let content: Content

    /// `border` is `line`; a stronger one marks the card in focus (the current arc). `background` is `surface`; only
    /// the done meal changes it (docs/decisions/0049). Cards of rows, which bring their own height, use a smaller
    /// `vertical` padding.
    public init(
        border: Color = Color.hts.line, background: Color = Color.hts.surface,
        vertical: CGFloat = HTSSpacing.space5, @ViewBuilder content: () -> Content
    ) {
        self.border = border
        self.background = background
        self.vertical = vertical
        self.content = content()
    }

    public var body: some View {
        content
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(.horizontal, HTSSpacing.space5)
            .padding(.vertical, vertical)
            .background(background, in: .hts(HTSRadius.lg))
            .overlay(RoundedRectangle.hts(HTSRadius.lg).strokeBorder(border, lineWidth: HTSStroke.hair))
    }
}

/// Progress ring with something in the middle, usually a number.
public struct HTSRing<Content: View>: View {
    private let value: Double
    private let size: CGFloat
    private let content: Content

    public init(value: Double, size: CGFloat = 64, @ViewBuilder content: () -> Content) {
        self.value = value
        self.size = size
        self.content = content()
    }

    public var body: some View {
        ZStack {
            Circle().inset(by: HTSStroke.bar / 2).stroke(Color.hts.track, lineWidth: HTSStroke.bar)
            Circle().inset(by: HTSStroke.bar / 2).trim(from: 0, to: min(max(value, 0), 1))
                .stroke(Color.hts.primary, style: StrokeStyle(lineWidth: HTSStroke.bar, lineCap: .round))
                .rotationEffect(.degrees(-90))
            content
        }
        .frame(width: size, height: size)
    }
}
