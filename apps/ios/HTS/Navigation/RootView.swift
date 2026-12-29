import HTSDesign
import HTSPersistence
import SwiftUI
import UIKit

enum AppTab: String, Hashable, CaseIterable {
    case home, arcs, diet, journal, profile

    var title: LocalizedStringKey {
        switch self {
        case .home: "Home"
        case .arcs: "Arcos"
        case .diet: "Alimentação"
        case .journal: "Diário"
        case .profile: "Perfil"
        }
    }

    var symbol: String {
        switch self {
        case .home: "square.grid.2x2"
        case .arcs: "dumbbell"
        case .diet: "fork.knife"
        case .journal: "calendar"
        case .profile: "person"
        }
    }
}

struct RootView: View {
    @Environment(AppModel.self) private var app
    /// `-HTSInitialTab profile` as a launch argument opens a specific tab (screenshots, UI tests).
    @State private var selection =
        UserDefaults.standard.string(forKey: "HTSInitialTab").flatMap(AppTab.init(rawValue:)) ?? .home

    @State private var homePath: [Route] = []
    @State private var arcsPath: [Route] = []
    @State private var profilePath: [Route] = []
    /// Bumped when the selected tab is tapped on its first page: that page scrolls to the top (#106).
    @State private var scrollToTop: [AppTab: Int] = [:]

    var body: some View {
        // The system tab bar, tinted with `primary` (docs/decisions/0043, 0047).
        TabView(selection: tabSelection) {
            Tab(AppTab.home.title, systemImage: AppTab.home.symbol, value: AppTab.home) {
                TabStack(path: $homePath) { HomeScreen() }.scrollToTopSignal(scrollToTop[.home])
            }
            Tab(AppTab.arcs.title, systemImage: AppTab.arcs.symbol, value: AppTab.arcs) {
                TabStack(path: $arcsPath) { ArcsScreen() }.scrollToTopSignal(scrollToTop[.arcs])
            }
            Tab(AppTab.diet.title, systemImage: AppTab.diet.symbol, value: AppTab.diet) {
                DietScreen().scrollToTopSignal(scrollToTop[.diet])
            }
            Tab(AppTab.journal.title, systemImage: AppTab.journal.symbol, value: AppTab.journal) {
                JournalScreen().scrollToTopSignal(scrollToTop[.journal])
            }
            Tab(AppTab.profile.title, systemImage: AppTab.profile.symbol, value: AppTab.profile) {
                TabStack(path: $profilePath) { ProfileScreen() }.scrollToTopSignal(scrollToTop[.profile])
            }
        }
        .tint(Color.hts.primary)
        // A tab left behind goes back to its first page (#98).
        .onChange(of: selection) { old, _ in
            switch old {
            case .home: homePath = []
            case .arcs: arcsPath = []
            case .profile: profilePath = []
            case .diet, .journal: break
            }
        }
        .preferredColorScheme(.dark)
        #if DEBUG
            .task(id: "\(app.athlete?.id.uuidString ?? "")-\(app.dataVersion)") { await openDemoPages() }
        #endif
        .fullScreenCover(isPresented: Bindable(app).showsActiveSession) {
            if let database = app.database, let session = app.activeSession {
                ActiveSessionScreen(
                    database: database, session: session,
                    defaultRestSeconds: app.athlete?.defaultRestSeconds ?? 90
                )
                .environment(app)
            }
        }
    }
}

#if DEBUG
    extension RootView {
        /// `-HTSOpenArc Forja` (and `-HTSOpenWorkout "Teste de Potência"`) open an arc on Arcos, and a workout of it
        /// (screenshots). `-HTSOpenPage progress` opens a page over the Home; see `Route.init(pageName:)`.
        fileprivate func openDemoPages() async {
            if app.athlete != nil, homePath.isEmpty,
                let route = UserDefaults.standard.string(forKey: "HTSOpenPage").flatMap(Route.init(pageName:))
            {
                homePath = [route]
            }
            guard arcsPath.isEmpty, let name = UserDefaults.standard.string(forKey: "HTSOpenArc"),
                let database = app.database, let athlete = app.athlete
            else { return }
            let service = ArcService(database)
            let season = try? await SeasonService(database).activeSeason(athleteId: athlete.id)
            let arcs =
                ((try? await service.summaries(athleteId: athlete.id, seasonId: season?.id)) ?? [])
                + ((try? await service.summaries(athleteId: athlete.id, seasonId: nil)) ?? [])
            guard let arc = arcs.first(where: { $0.arc.name == name })?.arc else { return }
            var path: [Route] = [.arc(arc.id)]
            if let workout = UserDefaults.standard.string(forKey: "HTSOpenWorkout"),
                let template = try? await PlanRepository(database).plan(arcId: arc.id)?.templates
                    .first(where: { $0.template.name == workout })
            {
                path.append(.workout(templateId: template.template.id))
            }
            selection = .arcs
            arcsPath = path
        }
    }
#endif

extension RootView {
    /// The system writes the same value when the selected tab is tapped again.
    fileprivate var tabSelection: Binding<AppTab> {
        Binding {
            selection
        } set: { tab in
            if tab == selection { reselect(tab) } else { selection = tab }
        }
    }

    /// Tapping the selected tab: pages on the stack go away; on the first page, it scrolls to the top (#106).
    fileprivate func reselect(_ tab: AppTab) {
        switch tab {
        case .home where !homePath.isEmpty: homePath = []
        case .arcs where !arcsPath.isEmpty: arcsPath = []
        case .profile where !profilePath.isEmpty: profilePath = []
        default: scrollToTop[tab, default: 0] += 1
        }
    }
}

#Preview {
    RootView().environment(AppModel(database: try? .inMemory(), apiConfiguration: nil))
}
