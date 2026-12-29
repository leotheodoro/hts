import HTSDesign
import HTSDomain
import HTSPersistence
import SwiftUI

/// Alimentação: the diet of the day in one card per meal, the week's free meals and the history
/// (docs/decisions/0049).
struct DietScreen: View {
    @Environment(AppModel.self) private var app
    @Environment(\.scenePhase) private var scenePhase
    @State private var model: DietModel?
    /// Yesterday can still be marked, like the habits.
    @State private var showsYesterday = false
    @State private var levelUp: LevelUp?

    private var shownDay: LocalDate { showsYesterday ? LocalDate.today.adding(days: -1) : .today }

    var body: some View {
        ScreenScaffold(title: "Alimentação") {
            if app.athlete != nil, let model, let day = model.day {
                if day.meals.isEmpty {
                    PlaceholderCard(label: "Sem dieta", text: "Sua dieta aparece aqui quando for cadastrada.")
                } else {
                    HTSSegmented(selection: $showsYesterday, options: [(false, "Hoje"), (true, "Ontem")])
                    VStack(spacing: HTSSpacing.space3) {
                        summaryCard(model, day)
                        ForEach(day.meals) { meal in mealCard(model, day, meal) }
                        if model.markError {
                            Text("Não foi possível salvar a refeição.").htsTextStyle(.caption)
                                .foregroundStyle(Color.hts.danger)
                                .frame(maxWidth: .infinity, alignment: .leading)
                        }
                    }
                    if let stats = model.stats { statsCard(stats) }
                }
            }
        }
        .task(
            id:
                "\(app.athlete?.id.uuidString ?? "")-\(app.dataVersion)-\(scenePhase == .active)-\(showsYesterday)"
        ) {
            guard let database = app.database, let athlete = app.athlete else { return }
            let model = self.model ?? DietModel(database: database, athleteId: athlete.id)
            await model.load(day: shownDay)
            self.model = model
        }
        .onChange(of: model?.levelUp) { _, new in
            if let new { levelUp = new }
        }
        .fullScreenCover(item: $levelUp) { shown in
            LevelUpView(levelUp: shown) {
                levelUp = nil
                model?.clearLevelUp()
            }
        }
    }

    // MARK: - Day

    private func summaryCard(_ model: DietModel, _ day: DietDaySummary) -> some View {
        HTSCard {
            HStack(alignment: .firstTextBaseline) {
                VStack(alignment: .leading, spacing: HTSSpacing.space1) {
                    Text("\(day.done) de \(day.total) refeições").htsTextStyle(.bodyStrong).monospacedDigit()
                    Text("Livres na semana: \(day.freeMealsLeft) de \(day.freeMealsPerWeek)").htsTextStyle(.caption)
                        .monospacedDigit().foregroundStyle(Color.hts.secondary)
                }
                Spacer()
                Text(verbatim: "\(model.dayXP) XP").htsTextStyle(.data).monospacedDigit()
                    .foregroundStyle(model.dayXP > 0 ? Color.hts.text : Color.hts.secondary)
            }
        }
        .accessibilityElement(children: .combine)
    }

    private func mealCard(_ model: DietModel, _ day: DietDaySummary, _ meal: MealSummary) -> some View {
        let done = meal.state != .pending
        return HTSCard(
            border: done ? Color.hts.success : Color.hts.line,
            background: done ? Color.hts.successSurface : Color.hts.surface
        ) {
            VStack(alignment: .leading, spacing: HTSSpacing.space3) {
                Button {
                    Task { if await model.toggle(meal) { app.noteLocalChange() } }
                } label: {
                    mealBody(meal).contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .accessibilityElement(children: .ignore)
                .accessibilityLabel(Text(verbatim: meal.meal.name))
                .accessibilityValue(accessibilityValue(meal))
                .accessibilityAddTraits(.isButton)
                if meal.meal.allowsFree, meal.state != .free, day.freeMealsLeft > 0 {
                    HTSButton("Marcar como livre", kind: .ghost) {
                        Task { if await model.markFree(meal) { app.noteLocalChange() } }
                    }
                }
            }
        }
        .sensoryFeedback(.success, trigger: done) { _, new in new }
    }

    private func mealBody(_ meal: MealSummary) -> some View {
        VStack(alignment: .leading, spacing: HTSSpacing.space3) {
            HStack(alignment: .top, spacing: HTSSpacing.space3) {
                VStack(alignment: .leading, spacing: HTSSpacing.space1) {
                    Text(verbatim: meal.meal.name).htsTextStyle(.uiSection).foregroundStyle(Color.hts.text)
                    Text(meal.state == .free ? LocalizedStringKey("Refeição livre") : macros(meal.meal))
                        .htsTextStyle(.caption).monospacedDigit().foregroundStyle(Color.hts.secondary)
                }
                Spacer(minLength: 0)
                Image(systemName: meal.state == .pending ? "circle" : "checkmark.circle.fill")
                    .font(.system(size: HTSSpacing.space6))
                    .foregroundStyle(meal.state == .pending ? Color.hts.lineStrong : Color.hts.success)
                    .accessibilityHidden(true)
            }
            if meal.state != .free {
                VStack(alignment: .leading, spacing: HTSSpacing.space1) {
                    ForEach(Array(meal.meal.items.enumerated()), id: \.offset) { _, item in
                        HStack(alignment: .firstTextBaseline, spacing: HTSSpacing.space3) {
                            Text(verbatim: item.name).htsTextStyle(.body).foregroundStyle(Color.hts.text)
                                .multilineTextAlignment(.leading)
                            Spacer(minLength: 0)
                            Text(verbatim: item.amount).htsTextStyle(.caption).monospacedDigit()
                                .foregroundStyle(Color.hts.secondary).multilineTextAlignment(.trailing)
                        }
                    }
                }
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    private func macros(_ meal: Meal) -> LocalizedStringKey {
        "\(meal.kcal) kcal · P \(meal.proteinG) g · C \(meal.carbG) g · G \(meal.fatG) g"
    }

    private func accessibilityValue(_ meal: MealSummary) -> Text {
        switch meal.state {
        case .pending: Text("Não feita")
        case .done: Text("Feita")
        case .free: Text("Refeição livre")
        }
    }

    // MARK: - History

    private func statsCard(_ stats: DietStats) -> some View {
        HTSCard {
            VStack(alignment: .leading, spacing: HTSSpacing.space3) {
                Text("Progresso").htsTextStyle(.bodyStrong)
                statRow("Dias completos", stats.fullDays)
                statRow("Dias com uma refeição a menos", stats.almostDays)
                statRow("Semanas completas", stats.perfectWeeks)
                statRow("Refeições livres", stats.freeMeals)
                Divider().overlay(Color.hts.line)
                ForEach(stats.meals) { count in
                    HStack {
                        Text(verbatim: count.meal.name).htsTextStyle(.body)
                        Spacer()
                        Text(count.days == 1 ? LocalizedStringKey("1 dia") : LocalizedStringKey("\(count.days) dias"))
                            .htsTextStyle(.dataSm).monospacedDigit().foregroundStyle(Color.hts.secondary)
                    }
                    .accessibilityElement(children: .combine)
                }
            }
        }
    }

    private func statRow(_ label: LocalizedStringKey, _ value: Int) -> some View {
        HStack {
            Text(label).htsTextStyle(.body)
            Spacer()
            Text(verbatim: "\(value)").htsTextStyle(.dataSm).monospacedDigit().foregroundStyle(Color.hts.secondary)
        }
        .accessibilityElement(children: .combine)
    }
}
