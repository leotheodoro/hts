import HTSDesign
import HTSDomain
import HTSPersistence
import SwiftUI

/// An arc and its workouts. Each workout opens the workout page, where it can be started.
struct ArcDetailScreen: View {
    let arcId: UUID
    @Environment(AppModel.self) private var app
    @State private var plan: ArcPlan?
    /// The day each treino teste was last done (#216).
    @State private var lastRuns: [UUID: LocalDate] = [:]
    @State private var pauseError: LocalizedStringKey?

    var body: some View {
        DetailScaffold {
            if let plan {
                VStack(alignment: .leading, spacing: HTSSpacing.space1) {
                    Text(verbatim: plan.arc.name).htsTextStyle(.uiTitle)
                    Text(statusLabel(plan)).htsTextStyle(.caption).foregroundStyle(Color.hts.secondary)
                    if let program = plan.arc.program {
                        Text(verbatim: program).htsTextStyle(.caption).foregroundStyle(Color.hts.secondary)
                    }
                }
                // Only the current arc with a duration pauses (#222, docs/decisions/0038).
                if plan.arc.status == .current, plan.arc.kind != .filler, plan.arc.weeks != nil {
                    pauseControl(plan)
                }
                VStack(alignment: .leading, spacing: HTSSpacing.space3) {
                    // A treino teste is always first (#216).
                    ForEach(
                        plan.templates.filter(\.template.isTest) + plan.templates.filter { !$0.template.isTest },
                        id: \.template.id
                    ) { template in
                        NavigationLink(value: Route.workout(templateId: template.template.id)) {
                            HTSCard {
                                HStack(spacing: HTSSpacing.space4) {
                                    RowMark {
                                        if template.template.isTest {
                                            Image(systemName: "stopwatch").accessibilityLabel("Teste")
                                        } else {
                                            Text(verbatim: template.template.letter)
                                        }
                                    }
                                    VStack(alignment: .leading, spacing: HTSSpacing.space1) {
                                        Text(verbatim: template.template.name)
                                            .htsTextStyle(.bodyStrong).multilineTextAlignment(.leading)
                                        if let focus = template.template.focus {
                                            Text(verbatim: focus).htsTextStyle(.caption)
                                                .foregroundStyle(Color.hts.secondary)
                                        }
                                        if template.template.isTest {
                                            Text(lastRunText(template.template.id)).htsTextStyle(.caption)
                                                .foregroundStyle(Color.hts.secondary)
                                        }
                                    }
                                    Spacer()
                                    Chevron()
                                }
                            }
                        }
                        .buttonStyle(.plain)
                    }
                }
            }
        }
        .task(id: "\(arcId)-\(app.dataVersion)") {
            guard let database = app.database else { return }
            plan = try? await PlanRepository(database).plan(arcId: arcId)
            var runs: [UUID: LocalDate] = [:]
            for template in plan?.templates ?? [] where template.template.isTest {
                runs[template.template.id] =
                    try? await SessionRepository(database).testRuns(templateId: template.template.id, limit: 1)
                    .first?.date
            }
            lastRuns = runs
        }
    }

    private func lastRunText(_ templateId: UUID) -> LocalizedStringKey {
        guard let date = lastRuns[templateId] else { return "Ainda não feito" }
        return "Última vez \(EvolutionTable.day(date))"
    }

    @ViewBuilder private func pauseControl(_ plan: ArcPlan) -> some View {
        let paused = ArcSchedule(plan).isPaused
        VStack(alignment: .leading, spacing: HTSSpacing.space2) {
            if paused {
                HTSButton("Retomar arco") { Task { await setPaused(false, arcId: plan.arc.id) } }
            } else {
                HTSButton("Pausar arco", kind: .ghost) { Task { await setPaused(true, arcId: plan.arc.id) } }
                Text("Pausado, o arco não conta na sequência nem no prazo. A Manutenção continua liberada.")
                    .htsTextStyle(.caption).foregroundStyle(Color.hts.secondary)
            }
            if let pauseError {
                Text(pauseError).htsTextStyle(.caption).foregroundStyle(Color.hts.danger)
            }
        }
    }

    private func setPaused(_ paused: Bool, arcId: UUID) async {
        guard let database = app.database else { return }
        do {
            if paused {
                try await ArcService(database).pause(arcId: arcId)
            } else {
                try await ArcService(database).resume(arcId: arcId)
            }
            pauseError = nil
            app.noteLocalChange()
        } catch PersistenceError.sessionInProgress {
            pauseError = "Termine ou descarte o treino em andamento antes de pausar."
        } catch {
            pauseError = "Não foi possível pausar o arco."
        }
    }

    private func statusLabel(_ plan: ArcPlan) -> LocalizedStringKey {
        let arc = plan.arc
        if arc.kind == .filler { return "Sempre disponível" }
        if arc.status == .current && ArcSchedule(plan).isPaused { return "Pausado" }
        switch arc.status {
        case .current: return "Atual"
        case .queued: return "Bloqueado"
        case .completed: return "Concluído"
        }
    }
}
