import HTSDesign
import HTSDomain
import HTSPersistence
import SwiftUI

/// Name of a habit: new or renamed. Shows the repository's error instead of saving an invalid name.
struct HabitNameSheet: View {
    enum Target: Identifiable {
        case new
        case rename(Habit)

        var id: String {
            switch self {
            case .new: "new"
            case .rename(let habit): habit.id.uuidString
            }
        }
    }

    let target: Target
    /// Runs after a successful save, with the database already written.
    var onSaved: () -> Void = {}

    @Environment(\.dismiss) private var dismiss
    @Environment(AppModel.self) private var app
    @State private var name = ""
    @State private var error: LocalizedStringKey?
    @State private var saving = false

    private var trimmed: String { name.trimmingCharacters(in: .whitespacesAndNewlines) }
    private var isValid: Bool { (1...HabitRepository.maxNameLength).contains(trimmed.count) }

    var body: some View {
        NavigationStack {
            VStack(alignment: .leading, spacing: HTSSpacing.space4) {
                HTSTextField(label: "NOME", text: $name, prompt: "Beber 4 L de água")
                if let error {
                    Text(error).htsTextStyle(.caption).foregroundStyle(Color.hts.redText)
                }
                Spacer(minLength: 0)
            }
            .padding(.horizontal, HTSSpacing.space5)
            .padding(.vertical, HTSSpacing.space4)
            .background(Color.hts.black)
            .navigationTitle(isNew ? "Novo hábito" : "Editar nome")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancelar") { dismiss() }.tint(Color.hts.bone)
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Salvar") { Task { await save() } }
                        .tint(Color.hts.bone)
                        .disabled(!isValid || saving)
                }
            }
        }
        .preferredColorScheme(.dark)
        .presentationDetents([.medium])
        .onAppear {
            if case .rename(let habit) = target { name = habit.name }
        }
    }

    private var isNew: Bool {
        if case .new = target { true } else { false }
    }

    private func save() async {
        guard let database = app.database, let athlete = app.athlete else { return }
        saving = true
        defer { saving = false }
        do {
            switch target {
            case .new: _ = try await HabitRepository(database).create(athleteId: athlete.id, name: name)
            case .rename(let habit): try await HabitRepository(database).rename(habit.id, name: name)
            }
            app.noteLocalChange()
            onSaved()
            dismiss()
        } catch HabitError.limitReached {
            error = "Limite de 5 hábitos."
        } catch HabitError.invalidName {
            error = "Use de 1 a 40 caracteres."
        } catch {
            self.error = "Não foi possível salvar o hábito."
        }
    }
}
