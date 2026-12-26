import HTSDesign
import HTSDomain
import HTSPersistence
import SwiftUI

/// One habit: streak, multiplier, next XP and the last 30 days. Yesterday and today are the only markable days.
struct HabitDetailScreen: View {
    let habitId: UUID

    @Environment(AppModel.self) private var app
    @Environment(\.dismiss) private var dismiss
    @State private var summary: HabitSummary?
    @State private var days: Set<LocalDate> = []
    @State private var renaming = false
    @State private var confirmDelete = false
    @State private var failed = false
    @State private var levelUp: LevelUp?
    /// A tap is being saved; a second tap waits for it (a double tap would show the window twice).
    @State private var saving = false
    /// Set once the habit is deleted, so the reload it triggers does not dismiss a second time.
    @State private var leaving = false

    private static let gridDays = 30
    private static let columns = 10

    var body: some View {
        DetailScaffold {
            if let summary {
                Text(verbatim: summary.habit.name).htsTextStyle(.uiTitle).foregroundStyle(Color.hts.text)
                statsCard(summary)
                gridCard()
                if failed {
                    Text("Não foi possível salvar o hábito.").htsTextStyle(.caption)
                        .foregroundStyle(Color.hts.danger)
                }
                HTSButton("Editar nome", kind: .ghost) { renaming = true }
                HTSButton("Excluir hábito", kind: .destructive) { confirmDelete = true }
                    .confirmationDialog("Excluir este hábito?", isPresented: $confirmDelete, titleVisibility: .visible)
                {
                    Button("Excluir hábito", role: .destructive) { Task { await delete() } }
                } message: {
                    Text("O histórico e o XP já ganho continuam.")
                }
            }
        }
        .sheet(isPresented: $renaming) {
            if let habit = summary?.habit { HabitNameSheet(target: .rename(habit)) }
        }
        .task(id: "\(habitId.uuidString)-\(app.dataVersion)") { await load() }
        .fullScreenCover(item: $levelUp) { shown in
            LevelUpView(levelUp: shown) { levelUp = nil }
        }
    }

    private func statsCard(_ summary: HabitSummary) -> some View {
        let rules = Progression().rules.habit
        let multiplierDay = rules.multiplierFromDay
        let next = summary.daysToNextXP
        return HTSCard {
            VStack(alignment: .leading, spacing: HTSSpacing.space3) {
                statRow("Sequência") {
                    Text("\(Self.dayCount(summary.streak.current)) · melhor \(summary.streak.best)")
                }
                statRow("Multiplicador") {
                    Text(summary.multiplied ? "×2 desde o dia \(multiplierDay)" : "a partir do dia \(multiplierDay)")
                }
                statRow("Próximo XP") {
                    Text(next == 1 ? LocalizedStringKey("em 1 dia") : LocalizedStringKey("em \(next) dias"))
                }
                // Where the XP goes: the athlete's level and Vitalidade (docs/decisions/0046).
                Text(
                    "Cada \(rules.cycleDays) dias seguidos dão \(rules.athleteXp) XP e \(rules.vitalityXp) de Vitalidade."
                )
                .htsTextStyle(.caption).foregroundStyle(Color.hts.secondary)
            }
        }
    }

    private static func dayCount(_ count: Int) -> String {
        count == 1 ? String(localized: "1 dia") : String(localized: "\(count) dias")
    }

    private func statRow(_ label: LocalizedStringKey, @ViewBuilder value: () -> some View) -> some View {
        HStack(alignment: .firstTextBaseline) {
            Text(label).htsTextStyle(.label).foregroundStyle(Color.hts.secondary)
            Spacer()
            value().htsTextStyle(.dataSm).monospacedDigit()
        }
    }

    private func gridCard() -> some View {
        let today = LocalDate.today
        let cells = (0..<Self.gridDays).map { today.adding(days: $0 - (Self.gridDays - 1)) }
        return HTSCard {
            VStack(alignment: .leading, spacing: HTSSpacing.space3) {
                Text("Últimos 30 dias").htsTextStyle(.label).foregroundStyle(Color.hts.secondary)
                LazyVGrid(
                    columns: Array(repeating: GridItem(.flexible(), spacing: HTSSpacing.space1), count: Self.columns),
                    spacing: HTSSpacing.space1
                ) {
                    ForEach(cells, id: \.self) { day in cell(day, today: today) }
                }
            }
        }
    }

    @ViewBuilder private func cell(_ day: LocalDate, today: LocalDate) -> some View {
        let done = days.contains(day)
        let square = RoundedRectangle.hts(HTSRadius.sm).fill(done ? Color.hts.primary : Color.hts.track).aspectRatio(
            1, contentMode: .fit)
        if day == today || day == today.adding(days: -1) {
            Button {
                Task { await set(day, done: !done, today: today) }
            } label: {
                // Hit area of at least 44 pt: wider and taller than the square, with the same layout size.
                square.overlay(
                    RoundedRectangle.hts(HTSRadius.sm).strokeBorder(Color.hts.lineStrong, lineWidth: HTSStroke.hair)
                )
                .padding(.vertical, HTSSpacing.space2)
                .padding(.trailing, day == today ? HTSSpacing.space4 : 0)
                .contentShape(Rectangle())
                .padding(.vertical, -HTSSpacing.space2)
                .padding(.trailing, day == today ? -HTSSpacing.space4 : 0)
            }
            .buttonStyle(.plain)
            .accessibilityLabel(Text(day == today ? "Hoje" : "Ontem"))
            .accessibilityValue(Text(done ? "marcado" : "não marcado"))
        } else {
            square.accessibilityHidden(true)
        }
    }

    private func load() async {
        guard let athlete = app.athlete, let database = app.database else { return }
        let repository = HabitRepository(database)
        // A failed read is not "the habit is gone": only pop when the read worked and the habit is not live.
        guard let all = try? await repository.active(athleteId: athlete.id, today: .today) else { return }
        summary = all.first { $0.id == habitId }
        days = (try? await repository.days(habitId: habitId)) ?? days
        if summary == nil, !leaving { dismiss() }
    }

    private func set(_ day: LocalDate, done: Bool, today: LocalDate) async {
        guard !saving, let athlete = app.athlete, let database = app.database else { return }
        saving = true
        defer { saving = false }
        do {
            let change = try await ProgressService(database).markHabit(
                athleteId: athlete.id, habitId: habitId, on: day, done: done, today: today)
            failed = false
            app.noteLocalChange()
            // Marking can close a cycle and raise the level (docs/decisions/0048); unmarking stays silent.
            if done, let result = LevelUp(change: change) { levelUp = result }
        } catch {
            failed = true
        }
    }

    private func delete() async {
        guard let database = app.database else { return }
        do {
            try await HabitRepository(database).delete(habitId)
            leaving = true
            app.noteLocalChange()
            dismiss()
        } catch {
            failed = true
        }
    }
}
