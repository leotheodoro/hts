import SwiftUI

/// Pages pushed inside the Home, Arcos and Perfil tabs.
enum Route: Hashable {
    case arc(UUID)
    case workout(templateId: UUID)
    case account
    case trainingSettings
    case battle
    case titles
    case attributes
    case habits
    case habit(UUID)
    case integrations
    case progress
    case evolution
    case exerciseEvolution(UUID)
    case seasons
    case season(UUID)
}

/// Navigation stack of a tab. The system bar stays hidden like the tab bar (docs/decisions/0022); pages draw their
/// own back button.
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
                        case .battle: BattleScreen()
                        case .titles: TitlesScreen()
                        case .attributes: AttributesScreen()
                        case .habits: HabitsScreen()
                        case .habit(let id): HabitDetailScreen(habitId: id)
                        case .integrations: IntegrationsScreen()
                        case .progress: ProgressScreen()
                        case .evolution: EvolutionScreen()
                        case .exerciseEvolution(let id): ExerciseEvolutionScreen(exerciseId: id)
                        case .seasons: SeasonsScreen()
                        case .season(let id): SeasonScreen(seasonId: id)
                        }
                    }
                    .toolbar(.hidden, for: .navigationBar)
                }
        }
    }
}
