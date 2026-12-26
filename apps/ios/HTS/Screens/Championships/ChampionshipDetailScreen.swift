import HTSDesign
import HTSDomain
import HTSPersistence
import SwiftUI

struct ChampionshipDetailScreen: View {
    let battleId: UUID

    @Environment(AppModel.self) private var app
    @Environment(\.dismiss) private var dismiss
    @State private var battle: Battle?
    @State private var name = ""
    @State private var date = Date.now
    @State private var error: String?
    @State private var confirmDelete = false
    @State private var saving = false

    var body: some View {
        DetailScaffold {
            if let battle {
                VStack(alignment: .leading, spacing: HTSSpacing.space4) {
                    HTSTextField(label: "Competição", text: $name, prompt: "Copa Hard To Submit")
                    HTSDateField("Data", date: $date)
                    if battle.daysUntil(.today) <= 0 {
                        VStack(alignment: .leading, spacing: HTSSpacing.space2) {
                            FieldLabel(text: "Resultado")
                            Picker(
                                "Resultado",
                                selection: Binding(
                                    get: { self.battle?.result },
                                    set: { save(result: $0) }
                                )
                            ) {
                                Text("Sem resultado").tag(BattleResult?.none)
                                ForEach(BattleResult.allCases, id: \.self) {
                                    Text($0.label).tag(BattleResult?.some($0))
                                }
                            }
                            .pickerStyle(.menu)
                            .tint(Color.hts.primary)
                        }
                    }
                    if hasChanges {
                        HTSButton("Salvar campeonato", kind: .ghost) { save(result: self.battle?.result) }
                            .disabled(saving)
                    }
                    if let error {
                        Text(verbatim: error).htsTextStyle(.caption).foregroundStyle(Color.hts.danger)
                    }
                    HTSButton("Excluir campeonato", kind: .destructive) { confirmDelete = true }
                        .disabled(saving)
                }
            }
        }
        .navigationTitle(battle?.name ?? "")
        .confirmationDialog("Excluir campeonato?", isPresented: $confirmDelete, titleVisibility: .visible) {
            Button("Excluir", role: .destructive) { delete() }
        }
        .task(id: app.dataVersion) {
            guard let database = app.database else { return }
            battle = try? await BattleRepository(database).find(id: battleId)
            if let battle {
                name = battle.name
                date = battle.date.date
            }
        }
    }

    private var hasChanges: Bool {
        let trimmed = name.trimmingCharacters(in: .whitespaces)
        guard !trimmed.isEmpty else { return false }
        guard let battle else { return false }
        return trimmed != battle.name || LocalDate(date, in: .current) != battle.date
    }

    private func save(result: BattleResult?) {
        guard !saving, let database = app.database else { return }
        saving = true
        Task {
            do {
                guard var updated = battle else { return }
                updated.name = name.trimmingCharacters(in: .whitespaces)
                updated.date = LocalDate(date, in: .current)
                updated.result = result
                try await BattleRepository(database).save(updated)
                battle = updated
                app.noteLocalChange()
                error = nil
            } catch {
                self.error = String(describing: error)
            }
            saving = false
        }
    }

    private func delete() {
        guard !saving, let database = app.database else { return }
        saving = true
        Task {
            do {
                try await BattleRepository(database).delete(battleId)
                app.noteLocalChange()
                dismiss()
            } catch {
                self.error = String(describing: error)
                saving = false
            }
        }
    }
}
