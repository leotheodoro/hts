import HTSDesign
import HTSDomain
import HTSPersistence
import SwiftUI

struct ChampionshipsScreen: View {
    @Environment(AppModel.self) private var app
    @State private var battles: [Battle] = []
    @State private var adding = false

    private var upcoming: [Battle] { battles.filter { $0.daysUntil(.today) >= 0 } }
    private var past: [Battle] { battles.filter { $0.daysUntil(.today) < 0 } }

    private var goldCount: Int { past.filter { $0.result == .gold }.count }
    private var silverCount: Int { past.filter { $0.result == .silver }.count }
    private var bronzeCount: Int { past.filter { $0.result == .bronze }.count }

    var body: some View {
        DetailScaffold {
            Text("Campeonatos").htsTextStyle(.uiTitle).foregroundStyle(Color.hts.text)
            if !past.isEmpty {
                summaryCard
            }
            HTSButton("Adicionar campeonato", kind: .ghost) { adding = true }
            if !upcoming.isEmpty {
                sectionHeader("Próximos")
                ForEach(upcoming) { battle in
                    championshipCard(battle) {
                        let days = battle.daysUntil(.today)
                        Text(days == 0 ? "Hoje" : (days == 1 ? "1 dia" : "\(days) dias"))
                            .htsTextStyle(.caption).foregroundStyle(Color.hts.secondary)
                            .monospacedDigit()
                    }
                }
            }
            if !past.isEmpty {
                sectionHeader("Anteriores")
                ForEach(past) { battle in
                    championshipCard(battle, border: battle.result?.borderColor) {
                        Text(battle.result?.label ?? "Sem resultado")
                            .htsTextStyle(.caption).foregroundStyle(Color.hts.secondary)
                    }
                }
            }
        }
        .sheet(isPresented: $adding) {
            ChampionshipFormSheet()
        }
        .task(id: "\(app.athlete?.id.uuidString ?? "")-\(app.dataVersion)") {
            guard let athlete = app.athlete, let database = app.database else { return }
            battles = (try? await BattleRepository(database).all(athleteId: athlete.id)) ?? []
        }
    }

    // MARK: - Summary

    private var summaryCard: some View {
        HTSCard {
            HStack(spacing: HTSSpacing.space5) {
                summaryItem(value: past.count, label: "Total")
                if goldCount > 0 { summaryItem(value: goldCount, label: "Ouro", color: Color.hts.podiumGold) }
                if silverCount > 0 { summaryItem(value: silverCount, label: "Prata", color: Color.hts.podiumSilver) }
                if bronzeCount > 0 { summaryItem(value: bronzeCount, label: "Bronze", color: Color.hts.podiumBronze) }
            }
            .frame(maxWidth: .infinity)
        }
    }

    private func summaryItem(value: Int, label: LocalizedStringKey, color: Color = Color.hts.text) -> some View {
        VStack(spacing: HTSSpacing.space1) {
            Text(verbatim: "\(value)").htsTextStyle(.data).foregroundStyle(color).monospacedDigit()
            Text(label).htsTextStyle(.caption).foregroundStyle(Color.hts.secondary)
        }
        .accessibilityElement(children: .combine)
    }

    // MARK: - List

    private func sectionHeader(_ title: LocalizedStringKey) -> some View {
        Text(title).htsTextStyle(.label).foregroundStyle(Color.hts.secondary)
            .padding(.top, HTSSpacing.space3)
    }

    private func championshipCard<Trailing: View>(
        _ battle: Battle, border: Color? = nil, @ViewBuilder trailing: () -> Trailing
    ) -> some View {
        NavigationLink(value: Route.championship(battle.id)) {
            HTSCard(border: border ?? Color.hts.line) {
                HStack {
                    Text(verbatim: battle.name).htsTextStyle(.body).foregroundStyle(Color.hts.text)
                        .multilineTextAlignment(.leading)
                    Spacer()
                    trailing()
                    Chevron()
                }
            }
        }
        .buttonStyle(.plain)
    }
}
