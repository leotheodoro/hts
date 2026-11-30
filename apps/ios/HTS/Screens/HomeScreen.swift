import HTSDesign
import HTSDomain
import HTSPersistence
import SwiftUI

struct HomeScreen: View {
    @Environment(AppModel.self) private var app
    @State private var model: HomeModel?
    @Environment(\.scenePhase) private var scenePhase
    @State private var recordingJiuJitsu = false

    var body: some View {
        ScreenScaffold(title: "Home") {
            if let athlete = app.athlete, let model {
                athleteCard(athlete, model)
                if let battle = model.battle, battle.daysUntil(.today) >= 0 { battleCard(battle) }
                workoutCard(model)
                weekCard(model)
                if !model.habits.isEmpty { habitsCard(model) }
                // Bone, never blood: the workout card keeps the main action (spec 2026-11-30).
                HTSButton("Registrar jiu-jitsu", kind: .ghost) { recordingJiuJitsu = true }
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
        .sheet(isPresented: $recordingJiuJitsu) {
            if let model { JiuJitsuSheet(model: model) }
        }
    }

    /// The whole card opens Progresso (#195).
    private func athleteCard(_ athlete: Athlete, _ model: HomeModel) -> some View {
        NavigationLink(value: Route.progress) {
            athleteCardBody(athlete, model)
        }
        .buttonStyle(.plain)
        .accessibilityHint("Abre o progresso")
    }

    private func athleteCardBody(_ athlete: Athlete, _ model: HomeModel) -> some View {
        NotchCard {
            VStack(alignment: .leading, spacing: HTSSpacing.space4) {
                HStack(spacing: HTSSpacing.space4) {
                    if let rank = model.history?.rank { RankBadge(rank: rank) }
                    VStack(alignment: .leading, spacing: HTSSpacing.space1) {
                        Text(verbatim: athlete.displayName).htsTextStyle(.uiSection)
                        if let history = model.history {
                            HStack(spacing: HTSSpacing.space2) {
                                Text(verbatim: "\(history.rank.name.uppercased()) · NÍVEL \(history.level)")
                                    .htsTextStyle(.label).foregroundStyle(Color.hts.grey)
                                PrestigeStars(count: history.prestige)
                            }
                        }
                    }
                    Spacer()
                    Image(systemName: "chevron.right").foregroundStyle(Color.hts.greyApp)
                        .accessibilityHidden(true)
                }
                if let level = model.levelProgress, let history = model.history {
                    VStack(alignment: .leading, spacing: HTSSpacing.space2) {
                        ProgressBar(value: level.fraction, highlighted: true).frame(height: HTSStroke.bar)
                        HStack {
                            Text("XP").htsTextStyle(.label).foregroundStyle(Color.hts.grey)
                            Spacer()
                            Text(verbatim: "\(history.lapXp) / \(level.end)").htsTextStyle(.dataSm).monospacedDigit()
                        }
                    }
                }
            }
        }
    }

    @ViewBuilder private func workoutCard(_ model: HomeModel) -> some View {
        if let session = app.activeSession {
            NotchCard {
                VStack(alignment: .leading, spacing: HTSSpacing.space3) {
                    Text("TREINO EM ANDAMENTO").htsTextStyle(.label).foregroundStyle(Color.hts.grey)
                    Text(verbatim: "\(session.planSnapshot.letter) · \(session.planSnapshot.name)")
                        .htsTextStyle(.uiSection)
                    HTSButton("Continuar") { app.showsActiveSession = true }
                }
            }
        } else if let next = model.next {
            // The whole card opens the workout page; workouts start only there (#86, #102).
            NavigationLink(value: Route.workout(templateId: next.plan.template.id)) {
                NotchCard {
                    HStack(spacing: HTSSpacing.space3) {
                        VStack(alignment: .leading, spacing: HTSSpacing.space3) {
                            Text("PRÓXIMO TREINO").htsTextStyle(.label).foregroundStyle(Color.hts.grey)
                            Text(verbatim: "\(next.plan.template.letter) · \(next.plan.template.name)")
                                .htsTextStyle(.uiSection)
                            Text(verbatim: [next.seasonName, next.arc.name].compactMap { $0 }.joined(separator: " · "))
                                .htsTextStyle(.caption).foregroundStyle(Color.hts.greyApp)
                            if next.plan.blocks.isEmpty {
                                Text("Este treino ainda não tem exercícios.")
                                    .htsTextStyle(.caption).foregroundStyle(Color.hts.greyApp)
                            }
                        }
                        Spacer()
                        Image(systemName: "chevron.right").foregroundStyle(Color.hts.greyApp)
                            .accessibilityHidden(true)
                    }
                }
            }
            .buttonStyle(.plain)
            .accessibilityHint("Abre o treino")
        } else if let arc = model.pausedArc {
            NotchCard {
                VStack(alignment: .leading, spacing: HTSSpacing.space3) {
                    Text("ARCO PAUSADO").htsTextStyle(.label).foregroundStyle(Color.hts.grey)
                    Text(verbatim: arc.name).htsTextStyle(.uiSection)
                    Text("Os treinos do arco voltam quando você retomar. A Manutenção continua liberada.")
                        .htsTextStyle(.caption).foregroundStyle(Color.hts.greyApp)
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
            PlaceholderCard(label: "PRÓXIMO TREINO", text: "Nenhum arco atual.")
        }
    }

    /// Countdown to A Batalha: alert card on `blood-deep` with the tape on top.
    private func battleCard(_ battle: Battle) -> some View {
        let days = battle.daysUntil(.today)
        return VStack(alignment: .leading, spacing: 0) {
            AlertTape()
            VStack(alignment: .leading, spacing: HTSSpacing.space2) {
                Text("A BATALHA").htsTextStyle(.label).foregroundStyle(Color.hts.redText)
                HStack(alignment: .firstTextBaseline) {
                    Text(verbatim: battle.name).htsTextStyle(.uiSection)
                    Spacer()
                    Text(days == 0 ? "Hoje" : (days == 1 ? "1 dia" : "\(days) dias")).htsTextStyle(.data)
                }
                Text(verbatim: battle.date.short).htsTextStyle(.dataSm).foregroundStyle(Color.hts.greyApp)
                if battle.isEve(.today) {
                    Text("Semana da Véspera. Faça os treinos do arco especial.")
                        .htsTextStyle(.caption).foregroundStyle(Color.hts.bone)
                }
            }
            .padding(HTSSpacing.space5)
        }
        .background(Color.hts.bloodDeep)
        .overlay(Rectangle().strokeBorder(Color.hts.blood, lineWidth: HTSStroke.hair))
    }

    private func weekCard(_ model: HomeModel) -> some View {
        NotchCard {
            VStack(alignment: .leading, spacing: HTSSpacing.space3) {
                HStack {
                    Text("ESTA SEMANA").htsTextStyle(.label).foregroundStyle(Color.hts.grey)
                    Spacer()
                    Text(
                        verbatim: model.weekGoal > 0
                            ? String(format: "%02d/%02d", model.weekDone, model.weekGoal)
                            : String(format: "%02d", model.weekDone)
                    )
                    .htsTextStyle(.data)
                }
                if let streak = model.streak, streak.current > 0 || streak.best > 0 {
                    HStack {
                        Text("SEQUÊNCIA").htsTextStyle(.label).foregroundStyle(Color.hts.grey)
                        Spacer()
                        Text(streak.current == 1 ? "1 semana" : "\(streak.current) semanas").htsTextStyle(.dataSm)
                        if streak.best > streak.current {
                            Text(verbatim: "· melhor \(streak.best)").htsTextStyle(.dataSm)
                                .foregroundStyle(Color.hts.greyApp)
                        }
                    }
                }
                if model.weekGoal > 0 {
                    HStack(spacing: HTSSpacing.space2) {
                        ForEach(0..<model.weekGoal, id: \.self) { index in
                            Rectangle()
                                .fill(index < model.weekDone ? Color.hts.bone : Color.hts.track)
                                .frame(height: HTSStroke.bar)
                        }
                    }
                }
            }
        }
    }

    private func habitsCard(_ model: HomeModel) -> some View {
        let done = model.habits.filter(\.doneToday).count
        return NotchCard {
            VStack(alignment: .leading, spacing: HTSSpacing.space1) {
                HStack {
                    Text("HÁBITOS DE HOJE").htsTextStyle(.label).foregroundStyle(Color.hts.grey)
                    Spacer()
                    Text(verbatim: "\(done)/\(model.habits.count)").htsTextStyle(.data).monospacedDigit()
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
                        .foregroundStyle(Color.hts.redText)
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
                .strikethrough(summary.doneToday)
                .foregroundStyle(summary.doneToday ? Color.hts.grey : Color.hts.bone)
                .frame(maxWidth: .infinity, alignment: .leading)
            HStack(spacing: HTSSpacing.space1) {
                Text(
                    summary.streak.current == 1
                        ? LocalizedStringKey("1 dia") : LocalizedStringKey("\(summary.streak.current) dias")
                )
                .htsTextStyle(.dataSm).monospacedDigit()
                if summary.multiplied { Text(verbatim: "×2").htsTextStyle(.dataSm) }
            }
            .foregroundStyle(Color.hts.greyApp)
        }
        .frame(minHeight: 44)
        .contentShape(Rectangle())
    }
}
