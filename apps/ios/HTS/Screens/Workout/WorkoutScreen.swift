import HTSDesign
import HTSDomain
import HTSPersistence
import SwiftUI

/// Read-only workout: blocks, exercises and prescriptions, with "Iniciar treino" when it can be trained.
struct WorkoutScreen: View {
    let templateId: UUID
    @Environment(AppModel.self) private var app
    @State private var model: WorkoutModel?

    var body: some View {
        DetailScaffold {
            if let model, let plan = model.plan, let arc = model.arc {
                header(plan, arc)
                if let evolution = model.evolution { EvolutionTable(evolution: evolution) }
                startSection(model)
                ForEach(plan.blocks, id: \.block.id) { block in
                    blockSection(block)
                }
            }
        }
        .task(id: "\(templateId)-\(app.dataVersion)") {
            guard let database = app.database else { return }
            let model = WorkoutModel(database: database, templateId: templateId)
            await model.load()
            self.model = model
        }
    }

    private func header(_ plan: TemplatePlan, _ arc: Arc) -> some View {
        VStack(alignment: .leading, spacing: HTSSpacing.space2) {
            Text(
                verbatim: plan.template.isTest
                    ? plan.template.name : "\(plan.template.letter) · \(plan.template.name)"
            ).htsTextStyle(.uiTitle)
            Text(plan.template.isTest ? "\(arc.name) · Teste" : "\(arc.name)")
                .htsTextStyle(.caption).foregroundStyle(Color.hts.secondary)
            if let focus = plan.template.focus {
                Text(verbatim: focus).htsTextStyle(.caption).foregroundStyle(Color.hts.secondary)
            }
        }
    }

    @ViewBuilder private func startSection(_ model: WorkoutModel) -> some View {
        switch model.start(hasActiveSession: app.activeSession != nil) {
        case .available:
            if let plan = model.plan {
                HTSButton(plan.template.isTest ? "Iniciar teste" : "Iniciar treino") {
                    Task { await app.startWorkout(plan) }
                }
            }
        case .busy:
            VStack(alignment: .leading, spacing: HTSSpacing.space2) {
                Text("Há um treino em andamento.").htsTextStyle(.caption).foregroundStyle(Color.hts.secondary)
                HTSButton("Continuar treino", kind: .ghost) { app.showsActiveSession = true }
            }
        case .locked:
            Text(model.arc?.status == .completed ? "Arco concluído." : "Arco bloqueado. Conclua o arco atual antes.")
                .htsTextStyle(.caption).foregroundStyle(Color.hts.secondary)
        case .empty:
            Text("Este treino ainda não tem exercícios.").htsTextStyle(.caption).foregroundStyle(Color.hts.secondary)
        }
    }

    private func blockSection(_ block: BlockPlan) -> some View {
        VStack(alignment: .leading, spacing: HTSSpacing.space3) {
            BlockLabel(
                kind: block.block.kind,
                minutes: block.block.kind == .fightRound ? block.block.durationMinutes : nil,
                attributes: block.block.attributes)
            HTSCard {
                VStack(alignment: .leading, spacing: HTSSpacing.space4) {
                    ForEach(block.exercises, id: \.prescription.id) { planned in
                        HStack(alignment: .center, spacing: HTSSpacing.space2) {
                            VStack(alignment: .leading, spacing: HTSSpacing.space1) {
                                Text(verbatim: planned.exercise.name).htsTextStyle(.bodyStrong)
                                Text(verbatim: prescription(planned)).htsTextStyle(.caption)
                                    .foregroundStyle(Color.hts.secondary)
                                if let notes = planned.prescription.notes { ExerciseNotes(text: notes) }
                            }
                            Spacer(minLength: 0)
                            if let video = planned.exercise.video {
                                VideoButton(url: video, exerciseName: planned.exercise.name)
                                    .padding(.vertical, -HTSSpacing.space3)
                            }
                        }
                    }
                }
            }
        }
    }

    private func prescription(_ planned: PlannedExercise) -> String {
        let p = planned.prescription
        var parts = [
            "\(TargetNotation.formatSets(min: p.setsMin, max: p.setsMax)) × "
                + TargetNotation.format(p.targets, unit: planned.exercise.unit, perSide: planned.exercise.perSide)
        ]
        if let rest = p.restSeconds { parts.append("desc. \(rest) s") }
        return parts.joined(separator: " · ")
    }
}

/// EVOLUÇÃO of a treino teste (#216): the run before and the last one, side by side, with the difference. Better in
/// `primary`, worse in `secondary`.
struct EvolutionTable: View {
    let evolution: TestEvolution

    var body: some View {
        VStack(alignment: .leading, spacing: HTSSpacing.space3) {
            Text("Evolução").htsTextStyle(.label).foregroundStyle(Color.hts.secondary)
            HTSCard {
                Grid(alignment: .trailing, horizontalSpacing: HTSSpacing.space3, verticalSpacing: HTSSpacing.space3) {
                    GridRow {
                        Text("Exercício").gridColumnAlignment(.leading)
                        if let previous = evolution.previousDate { Text(verbatim: Self.day(previous)) }
                        Text(verbatim: Self.day(evolution.latestDate))
                        if evolution.previousDate != nil { Color.clear.frame(width: 1, height: 1) }
                    }
                    .htsTextStyle(.label).foregroundStyle(Color.hts.secondary)
                    ForEach(evolution.rows, id: \.name) { row in
                        GridRow {
                            Text(verbatim: row.name).htsTextStyle(.body).foregroundStyle(Color.hts.primary)
                                .multilineTextAlignment(.leading)
                            if evolution.previousDate != nil { value(row.previous, color: Color.hts.secondary) }
                            value(row.latest, color: Color.hts.primary)
                            if evolution.previousDate != nil {
                                value(row.delta, color: row.trend == .better ? Color.hts.primary : Color.hts.secondary)
                            }
                        }
                    }
                }
            }
        }
    }

    private func value(_ text: String?, color: Color) -> some View {
        Text(verbatim: text ?? "—").htsTextStyle(.dataSm).monospacedDigit().foregroundStyle(color)
    }

    /// "14 set".
    static func day(_ date: LocalDate) -> String {
        guard let value = Calendar.current.date(from: DateComponents(year: date.year, month: date.month, day: date.day))
        else { return date.description }
        return value.formatted(.dateTime.day().month(.abbreviated).locale(Locale(identifier: "pt_BR")))
            .replacingOccurrences(of: ".", with: "").replacingOccurrences(of: " de ", with: " ")
    }
}
