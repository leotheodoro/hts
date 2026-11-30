import HTSDesign
import HTSDomain
import HTSPersistence
import SwiftUI

/// A jiu-jitsu log: day, duration and what it gave (spec 2026-11-30). There is no edit; a wrong log is deleted.
struct JiuJitsuDetailSheet: View {
    let model: JournalModel
    let training: JiuJitsuTraining

    @Environment(\.dismiss) private var dismiss
    @Environment(AppModel.self) private var app
    @State private var confirmDelete = false
    @State private var failed = false
    /// Set once the log is deleted, so a second tap does not delete or dismiss again.
    @State private var leaving = false

    var body: some View {
        let xp = Progression().jiuJitsuXP(minutes: training.durationMinutes)
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: HTSSpacing.space6) {
                    Text("Jiu-jitsu").htsTextStyle(.uiTitle)
                    VStack(spacing: 0) {
                        row("Dia", training.localDate.short)
                        row("Duração", JiuJitsuDuration.label(training.durationMinutes))
                        row("XP", "+\(xp.xp)")
                        row("GÁS", "+\(xp.conditioningXP)")
                        row("TÉC", "+\(xp.techniqueXP)")
                    }
                    if failed {
                        Text("Não foi possível excluir o registro.").htsTextStyle(.caption)
                            .foregroundStyle(Color.hts.redText)
                    }
                    HTSButton("Excluir registro", kind: .ghost) { confirmDelete = true }
                        .disabled(leaving)
                        .confirmationDialog(
                            "Excluir este registro?", isPresented: $confirmDelete, titleVisibility: .visible
                        ) {
                            Button("Excluir registro", role: .destructive) { Task { await delete() } }
                        } message: {
                            Text("O XP deste treino sai da sua progressão.")
                        }
                }
                .foregroundStyle(Color.hts.bone)
                .padding(.horizontal, HTSSpacing.space5)
                .padding(.vertical, HTSSpacing.space4)
            }
            .background(Color.hts.black)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Fechar") { dismiss() }.tint(Color.hts.bone)
                }
            }
        }
        .preferredColorScheme(.dark)
    }

    private func row(_ label: LocalizedStringKey, _ value: String) -> some View {
        HStack {
            Text(label).htsTextStyle(.body).foregroundStyle(Color.hts.greyApp)
            Spacer()
            Text(verbatim: value).htsTextStyle(.data).monospacedDigit()
        }
        .padding(.vertical, HTSSpacing.space3)
        .overlay(alignment: .bottom) { Rectangle().fill(Color.hts.line).frame(height: HTSStroke.hair) }
    }

    private func delete() async {
        guard !leaving else { return }
        leaving = true
        guard await model.delete(training) else {
            leaving = false
            failed = true
            return
        }
        app.noteLocalChange()
        dismiss()
    }
}
