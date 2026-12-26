import SwiftUI

/// Pages pushed inside the Home, Arcos and Perfil tabs.
enum Route: Hashable {
    case arc(UUID)
    case workout(templateId: UUID)
    case account
    case trainingSettings
    case championships
    case championship(UUID)
    case titles
    case attributes
    case habits
    case habit(UUID)
    case integrations
    case progress
    case evolution
    case exerciseEvolution(UUID)

    /// Pages without an id, by case name.
    init?(pageName: String) {
        let pages: [String: Route] = [
            "account": .account, "trainingSettings": .trainingSettings, "championships": .championships,
            "titles": .titles,
            "attributes": .attributes, "habits": .habits, "integrations": .integrations, "progress": .progress,
            "evolution": .evolution,
        ]
        guard let route = pages[pageName] else { return nil }
        self = route
    }
}

/// Navigation stack of a tab. The first page draws its own large title; pushed pages use the system bar, with its back
/// button and swipe (docs/decisions/0043).
struct TabStack<Content: View>: View {
    @Binding var path: [Route]
    @ViewBuilder let content: Content

    var body: some View {
        NavigationStack(path: $path) {
            content
                .toolbar(.hidden, for: .navigationBar)
                .navigationDestination(for: Route.self) { route in
                    Group {
                        switch route {
                        case .arc(let id): ArcDetailScreen(arcId: id)
                        case .workout(let id): WorkoutScreen(templateId: id)
                        case .account: AccountScreen()
                        case .trainingSettings: TrainingSettingsScreen()
                        case .championships: ChampionshipsScreen()
                        case .championship(let id): ChampionshipDetailScreen(battleId: id)
                        case .titles: TitlesScreen()
                        case .attributes: AttributesScreen()
                        case .habits: HabitsScreen()
                        case .habit(let id): HabitDetailScreen(habitId: id)
                        case .integrations: IntegrationsScreen()
                        case .progress: ProgressScreen()
                        case .evolution: EvolutionScreen()
                        case .exerciseEvolution(let id): ExerciseEvolutionScreen(exerciseId: id)
                        }
                    }
                    .toolbar(.visible, for: .navigationBar)
                    .toolbarRole(.editor)
                    .navigationBarTitleDisplayMode(.inline)
                }
        }
    }
}
