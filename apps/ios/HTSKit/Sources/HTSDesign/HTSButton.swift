import SwiftUI

public enum HTSButtonKind: Sendable {
    /// Main action: `primary` fill. One per screen.
    case primary
    /// Secondary action: `surface-raised` fill.
    case ghost
    /// Deletes something, after a confirmation: `danger` label.
    case destructive
    /// "Conectar Garmin" only: Garmin's blue.
    case garmin
}

/// Capsule button, 52 pt tall.
public struct HTSButtonStyle: ButtonStyle {
    public var kind: HTSButtonKind

    public init(_ kind: HTSButtonKind) {
        self.kind = kind
    }

    public func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .htsTextStyle(.bodyStrong)
            .foregroundStyle(label)
            .frame(maxWidth: .infinity, minHeight: 52)
            .padding(.horizontal, HTSSpacing.space5)
            .background(fill, in: .capsule)
            .contentShape(.capsule)
            .opacity(configuration.isPressed ? 0.8 : 1)
    }

    private var fill: Color {
        switch kind {
        case .primary: Color.hts.primary
        case .ghost, .destructive: Color.hts.surfaceRaised
        case .garmin: Color.hts.garmin
        }
    }

    private var label: Color {
        switch kind {
        case .primary: Color.hts.onPrimary
        case .ghost: Color.hts.primary
        case .destructive: Color.hts.danger
        case .garmin: Color.hts.onGarmin
        }
    }
}

/// App button. Labels start with a verb: "Iniciar treino", "Ver treino".
public struct HTSButton: View {
    private let title: LocalizedStringKey
    private let kind: HTSButtonKind
    private let action: () -> Void

    public init(_ title: LocalizedStringKey, kind: HTSButtonKind = .primary, action: @escaping () -> Void) {
        self.title = title
        self.kind = kind
        self.action = action
    }

    public var body: some View {
        Button(title, action: action).buttonStyle(HTSButtonStyle(kind))
    }
}
