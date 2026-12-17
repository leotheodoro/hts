import HTSDesign
import HTSDomain
import HTSPersistence
import SwiftUI

/// Perfil > Hábitos: the active habits (up to 5) and the way to add one.
struct HabitsScreen: View {
    @Environment(AppModel.self) private var app
    @State private var habits: [HabitSummary] = []
    @State private var adding = false

    private var maxActive: Int { Progression().rules.habit.maxActive }

    var body: some View {
        DetailScaffold {
            Text("Hábitos").htsTextStyle(.uiTitle).foregroundStyle(Color.hts.primary)
            HTSCard {
                VStack(alignment: .leading, spacing: 0) {
                    HStack {
                        Text("Ativos").htsTextStyle(.label).foregroundStyle(Color.hts.secondary)
                        Spacer()
                        Text(verbatim: "\(habits.count)/\(maxActive)").htsTextStyle(.data).monospacedDigit()
                    }
                    .padding(.bottom, HTSSpacing.space2)
                    ForEach(habits) { summary in
                        NavigationLink(value: Route.habit(summary.id)) {
                            HStack {
                                Text(verbatim: summary.habit.name).htsTextStyle(.body).foregroundStyle(
                                    Color.hts.primary
                                )
                                .multilineTextAlignment(.leading)
                                Spacer()
                                Chevron()
                            }
                            .frame(minHeight: 52)
                            .contentShape(Rectangle())
                        }
                        .buttonStyle(.plain)
                    }
                }
            }
            if habits.count >= maxActive {
                Text("Limite de \(maxActive) hábitos.").htsTextStyle(.caption).foregroundStyle(Color.hts.secondary)
            } else {
                HTSButton("Adicionar hábito", kind: .ghost) { adding = true }
            }
        }
        .sheet(isPresented: $adding) { HabitNameSheet(target: .new) }
        .task(id: "\(app.athlete?.id.uuidString ?? "")-\(app.dataVersion)") {
            guard let athlete = app.athlete, let database = app.database else { return }
            habits = (try? await HabitRepository(database).active(athleteId: athlete.id, today: .today)) ?? []
        }
    }
}
