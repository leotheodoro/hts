import HTSDesign
import SwiftUI

/// Common screen frame of a tab: the large title with the screen's round buttons on the right, then content.
struct ScreenScaffold<Content: View, Trailing: View>: View {
    let title: LocalizedStringKey
    /// Off on the Home, which has a card for the workout in progress.
    let showsSessionBar: Bool
    let trailing: Trailing
    let content: Content
    @Environment(\.scrollToTopSignal) private var scrollToTopSignal
    @Environment(AppModel.self) private var app
    @Namespace private var top

    init(
        title: LocalizedStringKey, showsSessionBar: Bool = true, @ViewBuilder trailing: () -> Trailing,
        @ViewBuilder content: () -> Content
    ) {
        self.title = title
        self.showsSessionBar = showsSessionBar
        self.trailing = trailing()
        self.content = content()
    }

    var body: some View {
        ScrollViewReader { proxy in
            scroll.onChange(of: scrollToTopSignal) {
                withAnimation { proxy.scrollTo(top, anchor: .top) }
            }
        }
    }

    private var scroll: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: HTSSpacing.space6) {
                HStack(spacing: HTSSpacing.space3) {
                    Text(title)
                        .htsTextStyle(.uiTitle)
                        .accessibilityAddTraits(.isHeader)
                    Spacer(minLength: 0)
                    if case .offline = app.health { APIDownMark() }
                    trailing
                }
                .frame(minHeight: 44)
                .id(top)
                content
            }
            .padding(.horizontal, HTSSpacing.space5)
            .padding(.vertical, HTSSpacing.space4)
            .frame(maxWidth: .infinity, alignment: .leading)
        }
        .safeAreaInset(edge: .bottom, spacing: 0) { if showsSessionBar { ActiveSessionBar() } }
        .background(Color.hts.background)
        .foregroundStyle(Color.hts.primary)
    }
}

extension ScreenScaffold where Trailing == EmptyView {
    init(title: LocalizedStringKey, @ViewBuilder content: () -> Content) {
        self.init(title: title, trailing: { EmptyView() }, content: content)
    }
}

extension EnvironmentValues {
    /// Changes when the selected tab is tapped again on its first page (#106).
    @Entry var scrollToTopSignal = 0
}

extension View {
    func scrollToTopSignal(_ value: Int?) -> some View {
        environment(\.scrollToTopSignal, value ?? 0)
    }
}

/// Pushed page, under the system's back button.
struct DetailScaffold<Content: View>: View {
    @ViewBuilder let content: Content

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: HTSSpacing.space6) {
                content
            }
            .padding(.horizontal, HTSSpacing.space5)
            .padding(.vertical, HTSSpacing.space3)
            .frame(maxWidth: .infinity, alignment: .leading)
        }
        .safeAreaInset(edge: .bottom, spacing: 0) { ActiveSessionBar() }
        .background(Color.hts.background)
        .foregroundStyle(Color.hts.primary)
    }
}

/// A label and a short message, for empty states.
struct PlaceholderCard: View {
    let label: LocalizedStringKey
    let text: LocalizedStringKey

    var body: some View {
        HTSCard {
            VStack(alignment: .leading, spacing: HTSSpacing.space1) {
                Text(label).htsTextStyle(.uiSection).foregroundStyle(Color.hts.primary)
                Text(text).htsTextStyle(.caption).foregroundStyle(Color.hts.secondary)
            }
        }
    }
}

/// Shows beside the title while the API does not answer /health (#139).
struct APIDownMark: View {
    var body: some View {
        Image(systemName: "icloud.slash").foregroundStyle(Color.hts.secondary)
            .accessibilityLabel("A API está fora do ar. Os dados ficam no aparelho.")
    }
}
