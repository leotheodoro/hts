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

    var body: some View {
        DetailScaffold {
            Text("Campeonatos").htsTextStyle(.uiTitle).foregroundStyle(Color.hts.text)
            if !battles.isEmpty {
                HTSCard {
                    VStack(alignment: .leading, spacing: 0) {
                        if !upcoming.isEmpty {
                            Text("Próximos").htsTextStyle(.label).foregroundStyle(Color.hts.secondary)
                                .padding(.bottom, HTSSpacing.space2)
                            ForEach(upcoming) { battle in
                                championshipRow(battle) {
                                    let days = battle.daysUntil(.today)
                                    Text(days == 0 ? "Hoje" : (days == 1 ? "1 dia" : "\(days) dias"))
                                        .htsTextStyle(.caption).foregroundStyle(Color.hts.secondary)
                                        .monospacedDigit()
                                }
                            }
                        }
                        if !past.isEmpty {
                            if !upcoming.isEmpty {
                                Spacer().frame(height: HTSSpacing.space3)
                            }
                            Text("Anteriores").htsTextStyle(.label).foregroundStyle(Color.hts.secondary)
                                .padding(.bottom, HTSSpacing.space2)
                            ForEach(past) { battle in
                                championshipRow(battle) {
                                    Text(battle.result?.label ?? "Sem resultado")
                                        .htsTextStyle(.caption).foregroundStyle(Color.hts.secondary)
                                }
                            }
                        }
                    }
                }
            }
            HTSButton("Adicionar campeonato", kind: .ghost) { adding = true }
        }
        .sheet(isPresented: $adding) {
            ChampionshipFormSheet()
        }
        .task(id: "\(app.athlete?.id.uuidString ?? "")-\(app.dataVersion)") {
            guard let athlete = app.athlete, let database = app.database else { return }
            battles = (try? await BattleRepository(database).all(athleteId: athlete.id)) ?? []
        }
    }

    private func championshipRow<Trailing: View>(
        _ battle: Battle, @ViewBuilder trailing: () -> Trailing
    ) -> some View {
        NavigationLink(value: Route.championship(battle.id)) {
            HStack {
                Text(verbatim: battle.name).htsTextStyle(.body).foregroundStyle(Color.hts.text)
                    .multilineTextAlignment(.leading)
                Spacer()
                trailing()
                Chevron()
            }
            .frame(minHeight: 52)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
    }
}
