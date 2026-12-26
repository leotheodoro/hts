import HTSDesign
import HTSDomain
import HTSPersistence
import SwiftUI

struct HomeScreen: View {
    @Environment(AppModel.self) private var app
    @State private var model: HomeModel?
    @Environment(\.scenePhase) private var scenePhase
    /// `-HTSOpenJiuJitsu YES` opens the form (screenshots).
    @State private var recordingJiuJitsu = UserDefaults.standard.bool(forKey: "HTSOpenJiuJitsu")
    /// The level-up on screen (docs/decisions/0048).
    @State private var levelUp: LevelUp? = Self.demoLevelUp
    /// A level-up of the jiu-jitsu sheet, held until the sheet is gone: a cover presented while a sheet is going
    /// away can be dropped.
    @State private var levelUpAfterSheet: LevelUp?

    var body: some View {
        ScreenScaffold(title: "Home", showsSessionBar: false) {
            IconButton(symbol: "plus", label: "Registrar jiu-jitsu") { recordingJiuJitsu = true }
                .disabled(model == nil)
        } content: {
            if app.athlete != nil, let model {
                VStack(spacing: HTSSpacing.space3) {
                    if let battle = model.battle { battleCard(battle) }
                    if hasWideWorkout(model) {
                        workoutCard(model)
                        levelRow(model)
                    } else if let next = model.next {
                        HStack(spacing: HTSSpacing.space3) {
                            nextWorkoutTile(next)
                            levelTile(model)
                        }
                    }
                    weekCard(model)
                    if !model.habits.isEmpty { habitsCard(model) }
                }
            }
        }
        .task(
            id:
                "\(app.athlete?.id.uuidString ?? "")-\(app.activeSession?.id.uuidString ?? "none")-\(app.dataVersion)-\(scenePhase == .active)"
        ) {
            guard let database = app.database, let athlete = app.athlete else { return }
            let model = self.model ?? HomeModel(database: database, athleteId: athlete.id)
            await model.load()
            self.model = model
        }
        .sheet(isPresented: $recordingJiuJitsu, onDismiss: showLevelUpAfterSheet) {
            if let model { JiuJitsuSheet(model: model) { levelUpAfterSheet = $0 } }
        }
        // Habits: the model publishes the level-up of a mark.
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

    private func showLevelUpAfterSheet() {
        guard let pending = levelUpAfterSheet else { return }
        levelUpAfterSheet = nil
        levelUp = pending
    }

    /// `-HTSDemoLevelUp YES` (or `rank`) opens the window with sample data (screenshots).
    private static var demoLevelUp: LevelUp? {
        #if DEBUG
            LevelUp.requestedDemo
        #else
            nil
        #endif
    }

    /// A workout in progress, a paused arc or no arc take the full width; the next workout is a tile beside the level.
    private func hasWideWorkout(_ model: HomeModel) -> Bool { app.activeSession != nil || model.next == nil }

    /// Square-ish widget: a figure on top, then title and caption.
    private func tile(
        _ title: String, _ caption: String, @ViewBuilder figure: () -> some View
    ) -> some View {
        HTSCard {
            VStack(alignment: .leading, spacing: HTSSpacing.space1) {
                figure()
                Spacer(minLength: HTSSpacing.space5)
                Text(verbatim: title).htsTextStyle(.bodyStrong).lineLimit(2).multilineTextAlignment(.leading)
                Text(verbatim: caption).htsTextStyle(.caption).foregroundStyle(Color.hts.secondary).lineLimit(1)
            }
            .frame(minHeight: 140)
        }
        .accessibilityElement(children: .combine)
    }

    /// The ring is the arc's progress. The tile opens the workout page; workouts start only there (#86, #102).
    private func nextWorkoutTile(_ next: HomeModel.NextWorkout) -> some View {
        NavigationLink(value: Route.workout(templateId: next.plan.template.id)) {
            tile(next.plan.template.name, String(localized: "Próximo treino")) {
                HTSRing(value: next.total.map { Double(next.completed) / Double(max($0, 1)) } ?? 0) {
                    Text(verbatim: next.plan.template.letter).htsTextStyle(.data)
                }
                .accessibilityHidden(true)
            }
        }
        .buttonStyle(.plain)
        .accessibilityHint("Abre o treino")
    }

    /// Opens Progresso (#195).
    @ViewBuilder private func levelTile(_ model: HomeModel) -> some View {
        if let history = model.history, let level = model.levelProgress {
            NavigationLink(value: Route.progress) {
                // The rank mark carries the rank and its colour (docs/decisions/0047), beside the ring of the next workout.
                tile(String(localized: "Nível \(history.level)"), "\(history.totalXp) / \(level.end) XP") {
                    RankBadge(rank: history.rank).frame(height: 64)
                }
            }
            .buttonStyle(.plain)
            .accessibilityHint("Abre o progresso")
        }
    }

    /// The level as a row, when the next workout is not beside it.
    @ViewBuilder private func levelRow(_ model: HomeModel) -> some View {
        if let history = model.history, let level = model.levelProgress {
            NavigationLink(value: Route.progress) {
                HTSCard {
                    HStack(spacing: HTSSpacing.space4) {
                        RankBadge(rank: history.rank).accessibilityHidden(true)
                        VStack(alignment: .leading, spacing: HTSSpacing.space1) {
                            Text(verbatim: history.rank.label).htsTextStyle(.bodyStrong)
                            Text(verbatim: "\(history.totalXp) / \(level.end) XP").htsTextStyle(.caption)
                                .foregroundStyle(Color.hts.secondary)
                        }
                        Spacer(minLength: 0)
                        Text("Nível \(history.level)").htsTextStyle(.data)
                    }
                }
                .accessibilityElement(children: .combine)
            }
            .buttonStyle(.plain)
            .accessibilityHint("Abre o progresso")
        }
    }

    @ViewBuilder private func workoutCard(_ model: HomeModel) -> some View {
        if let session = app.activeSession {
            HTSCard {
                VStack(alignment: .leading, spacing: HTSSpacing.space3) {
                    VStack(alignment: .leading, spacing: HTSSpacing.space1) {
                        Text(verbatim: session.planSnapshot.name).htsTextStyle(.uiSection)
                        Text("Treino em andamento").htsTextStyle(.caption).foregroundStyle(Color.hts.secondary)
                    }
                    HTSButton("Continuar") { app.showsActiveSession = true }
                }
            }
        } else if let arc = model.pausedArc {
            HTSCard {
                VStack(alignment: .leading, spacing: HTSSpacing.space3) {
                    VStack(alignment: .leading, spacing: HTSSpacing.space1) {
                        Text(verbatim: arc.name).htsTextStyle(.uiSection)
                        Text("Arco pausado").htsTextStyle(.caption).foregroundStyle(Color.hts.secondary)
                    }
                    Text("Os treinos do arco voltam quando você retomar. A Manutenção continua liberada.")
                        .htsTextStyle(.caption).foregroundStyle(Color.hts.secondary)
                    HTSButton("Retomar arco") {
                        Task {
                            guard let database = app.database else { return }
                            try? await ArcService(database).resume(arcId: arc.id)
                            app.noteLocalChange()
                        }
                    }
                }
            }
        } else {
            PlaceholderCard(label: "Próximo treino", text: "Nenhum arco atual.")
        }
    }

    /// Countdown to the nearest championship, or a prompt to conclude a past one.
    private func battleCard(_ battle: Battle) -> some View {
        let days = battle.daysUntil(.today)
        let isFuture = days >= 0
        return NavigationLink(value: Route.championship(battle.id)) {
            HTSCard {
                HStack(spacing: HTSSpacing.space4) {
                    VStack(alignment: .leading, spacing: HTSSpacing.space1) {
                        Text(verbatim: battle.name).htsTextStyle(.bodyStrong)
                        if isFuture {
                            Text(battle.isEve(.today) ? "Semana da Véspera" : "Campeonato")
                                .htsTextStyle(.caption).foregroundStyle(Color.hts.secondary)
                        } else {
                            Text("Concluir campeonato")
                                .htsTextStyle(.caption).foregroundStyle(Color.hts.secondary)
                        }
                    }
                    Spacer(minLength: 0)
                    if isFuture {
                        Text(days == 0 ? "Hoje" : (days == 1 ? "1 dia" : "\(days) dias")).htsTextStyle(.data)
                    }
                }
            }
        }
        .buttonStyle(.plain)
        .accessibilityElement(children: .combine)
    }

    /// Three months of training days and, below, the week's goal as a ring.
    private func weekCard(_ model: HomeModel) -> some View {
        HTSCard {
            VStack(alignment: .leading, spacing: HTSSpacing.space5) {
                DotCalendar(trained: model.trainedDays)
                HStack(spacing: HTSSpacing.space4) {
                    HTSRing(value: Double(model.weekDone) / Double(max(model.weekGoal, 1)), size: 48) {
                        Text(verbatim: "\(model.weekDone)").htsTextStyle(.bodyStrong)
                    }
                    VStack(alignment: .leading, spacing: HTSSpacing.space1) {
                        Text("Esta semana").htsTextStyle(.bodyStrong)
                        Text(verbatim: weekCaption(model)).htsTextStyle(.caption).foregroundStyle(Color.hts.secondary)
                    }
                }
                .accessibilityElement(children: .combine)
            }
        }
    }

    /// "Meta de 3 · 2 semanas seguidas · melhor 5": only the parts that apply.
    private func weekCaption(_ model: HomeModel) -> String {
        var parts: [String] = []
        if model.weekGoal > 0 { parts.append(String(localized: "Meta de \(model.weekGoal)")) }
        if let streak = model.streak {
            if streak.current > 0 {
                parts.append(
                    streak.current == 1
                        ? String(localized: "1 semana seguida")
                        : String(localized: "\(streak.current) semanas seguidas"))
            }
            if streak.best > streak.current { parts.append(String(localized: "melhor \(streak.best)")) }
        }
        return parts.isEmpty ? String(localized: "Sem meta") : parts.joined(separator: " · ")
    }

    private func habitsCard(_ model: HomeModel) -> some View {
        let done = model.habits.filter(\.doneToday).count
        return HTSCard {
            VStack(alignment: .leading, spacing: HTSSpacing.space1) {
                HStack {
                    Text("Hábitos de hoje").htsTextStyle(.bodyStrong)
                    Spacer()
                    Text(verbatim: "\(done)/\(model.habits.count)").htsTextStyle(.dataSm)
                        .foregroundStyle(Color.hts.secondary)
                }
                .padding(.bottom, HTSSpacing.space2)
                ForEach(model.habits) { summary in
                    Button {
                        Task {
                            if await model.toggle(summary.id) { app.noteLocalChange() }
                        }
                    } label: {
                        habitRow(summary)
                    }
                    .buttonStyle(.plain)
                    .accessibilityElement(children: .ignore)
                    .accessibilityLabel(Text(verbatim: summary.habit.name))
                    .accessibilityValue(habitAccessibilityValue(summary))
                    .accessibilityAddTraits(.isButton)
                }
                if model.habitError {
                    Text("Não foi possível salvar o hábito.").htsTextStyle(.caption)
                        .foregroundStyle(Color.hts.danger)
                }
            }
        }
    }

    private func habitAccessibilityValue(_ summary: HabitSummary) -> Text {
        let state = summary.doneToday ? String(localized: "Feito hoje") : String(localized: "Não feito hoje")
        let count = summary.streak.current
        let days = count == 1 ? String(localized: "1 dia") : String(localized: "\(count) dias")
        var parts = [state, days]
        if summary.multiplied { parts.append(String(localized: "multiplicador 2")) }
        return Text(verbatim: parts.joined(separator: ", "))
    }

    private func habitRow(_ summary: HabitSummary) -> some View {
        HStack(spacing: HTSSpacing.space3) {
            HabitCheckbox(done: summary.doneToday)
            Text(verbatim: summary.habit.name).htsTextStyle(.body)
                .foregroundStyle(summary.doneToday ? Color.hts.secondary : Color.hts.text)
                .frame(maxWidth: .infinity, alignment: .leading)
            HStack(spacing: HTSSpacing.space1) {
                Text(
                    summary.streak.current == 1
                        ? LocalizedStringKey("1 dia") : LocalizedStringKey("\(summary.streak.current) dias")
                )
                .htsTextStyle(.caption)
                if summary.multiplied { Text(verbatim: "×2").htsTextStyle(.caption) }
            }
            .foregroundStyle(Color.hts.secondary)
        }
        .frame(minHeight: 44)
        .contentShape(Rectangle())
    }
}
