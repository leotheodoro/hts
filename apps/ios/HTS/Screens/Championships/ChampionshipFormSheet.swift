import HTSDesign
import HTSDomain
import HTSPersistence
import SwiftUI

struct ChampionshipFormSheet: View {
    @Environment(AppModel.self) private var app
    @Environment(\.dismiss) private var dismiss
    @State private var name = ""
    @State private var date = Date.now
    @State private var saving = false
    @State private var error: String?

    var body: some View {
        NavigationStack {
            VStack(alignment: .leading, spacing: HTSSpacing.space4) {
                HTSTextField(label: "Competição", text: $name, prompt: "Copa Hard To Submit")
                HTSDateField("Data", date: $date)
                if let error {
                    Text(verbatim: error).htsTextStyle(.caption).foregroundStyle(Color.hts.danger)
                }
                Spacer()
            }
            .padding(.horizontal, HTSSpacing.space4)
            .padding(.top, HTSSpacing.space4)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancelar") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Cadastrar") { save() }
                        .disabled(name.trimmingCharacters(in: .whitespaces).isEmpty || saving)
                }
            }
            .navigationTitle("Novo campeonato")
            .navigationBarTitleDisplayMode(.inline)
        }
    }

    private func save() {
        guard !saving else { return }
        saving = true
        guard let database = app.database, let athlete = app.athlete else { return }
        Task {
            do {
                let localDate = LocalDate(date, in: .current)
                let season = try await SeasonService(database).activeSeason(athleteId: athlete.id)
                let battle = Battle(
                    id: UUIDv7.make(), athleteId: athlete.id, seasonId: season?.id,
                    name: name.trimmingCharacters(in: .whitespaces), date: localDate, createdAt: .now)
                try await BattleRepository(database).save(battle)
                app.noteLocalChange()
                dismiss()
            } catch {
                self.error = String(describing: error)
                saving = false
            }
        }
    }
}
