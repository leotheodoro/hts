import HTSDesign
import HTSDomain
import HTSPersistence
import SwiftUI

/// Logs a jiu-jitsu class (docs/decisions/0040): duration in 30-minute blocks, a day up to a week back and a preview
/// of what it gives. When the log makes the athlete level up, the sheet shows the new level (and rank or prestige)
/// before it closes.
struct JiuJitsuSheet: View {
    let model: HomeModel

    @Environment(\.dismiss) private var dismiss
    @Environment(AppModel.self) private var app
    @State private var minutes = 60
    @State private var day = LocalDate.today
    @State private var saving = false
    @State private var levelUp: JiuJitsuLevelUp?
    @State private var failed = false

    /// Days that can be logged: today back to a week ago.
    private static let daysBack = 7
    private static let dayColumns = 4

    private let today = LocalDate.today
    private var rules: ProgressionRules.JiuJitsu { Progression().rules.jiuJitsu }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: HTSSpacing.space6) {
                    if let levelUp { levelUpView(levelUp) } else { form }
                }
                .padding(.horizontal, HTSSpacing.space5)
                .padding(.vertical, HTSSpacing.space4)
            }
            .background(Color.hts.background)
            .navigationTitle("Treino de jiu-jitsu")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                if levelUp == nil {
                    ToolbarItem(placement: .cancellationAction) {
                        Button("Cancelar") { dismiss() }.tint(Color.hts.primary)
                    }
                }
            }
        }
        .preferredColorScheme(.dark)
        .presentationDetents([.large])
    }

    @ViewBuilder private var form: some View {
        HTSStepper(
            "Duração", value: $minutes, in: rules.blockMinutes...rules.maxMinutes, step: rules.blockMinutes,
            format: JiuJitsuDuration.label)
        VStack(alignment: .leading, spacing: HTSSpacing.space3) {
            Text("Dia").htsTextStyle(.label).foregroundStyle(Color.hts.secondary)
            LazyVGrid(
                columns: Array(
                    repeating: GridItem(.flexible(), spacing: HTSSpacing.space2), count: Self.dayColumns),
                spacing: HTSSpacing.space2
            ) {
                ForEach(0...Self.daysBack, id: \.self) { back in
                    let option = today.adding(days: -back)
                    DayChip(title: Self.dayTitle(back: back, day: option), selected: day == option) {
                        day = option
                    }
                }
            }
        }
        let xp = Progression().jiuJitsuXP(minutes: minutes)
        Text("+\(xp.xp) XP · GÁS +\(xp.conditioningXP) · TÉC +\(xp.techniqueXP)")
            .htsTextStyle(.dataSm).monospacedDigit().foregroundStyle(Color.hts.secondary)
        if failed {
            Text("Não foi possível registrar o treino.").htsTextStyle(.caption)
                .foregroundStyle(Color.hts.danger)
        }
        HTSButton("Registrar treino") { Task { await save() } }
            .disabled(saving)
    }

    private func levelUpView(_ levelUp: JiuJitsuLevelUp) -> some View {
        VStack(alignment: .leading, spacing: HTSSpacing.space5) {
            // A completed lap (ADR 0041): "PRESTÍGIO" with the new stars, back to Recruta.
            if let prestige = levelUp.prestige {
                HStack(spacing: HTSSpacing.space3) {
                    Text("Prestígio").htsTextStyle(.label).foregroundStyle(Color.hts.secondary).accessibilityHidden(
                        true)
                    PrestigeStars(count: prestige, style: .uiSection)
                }
            }
            HStack(spacing: HTSSpacing.space4) {
                if let rank = levelUp.rank { RankBadge(rank: rank) }
                VStack(alignment: .leading, spacing: HTSSpacing.space1) {
                    Text("Nível \(levelUp.level)").htsTextStyle(.uiSection).monospacedDigit()
                        .foregroundStyle(Color.hts.primary)
                    if let rank = levelUp.rank {
                        Text(verbatim: rank.name).htsTextStyle(.label).foregroundStyle(Color.hts.secondary)
                    }
                }
            }
            HTSButton("Fechar", kind: .ghost) { dismiss() }
        }
    }

    private static func dayTitle(back: Int, day: LocalDate) -> Text {
        switch back {
        case 0: Text("Hoje")
        case 1: Text("Ontem")
        default: Text(verbatim: day.short)
        }
    }

    private func save() async {
        guard !saving else { return }
        saving = true
        defer { saving = false }
        let result = await model.recordJiuJitsu(minutes: minutes, on: day, today: today)
        failed = model.jiuJitsuError
        guard !failed else { return }
        app.noteLocalChange()
        if let result { levelUp = result } else { dismiss() }
    }
}

private struct DayChip: View {
    let title: Text
    let selected: Bool
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            title
                .font(.hts(.label))
                .lineLimit(1).minimumScaleFactor(0.8)
                .foregroundStyle(selected ? Color.hts.onPrimary : Color.hts.primary)
                .frame(maxWidth: .infinity, minHeight: 44)
                .background(selected ? Color.hts.primary : Color.hts.surfaceRaised, in: .capsule)
                .contentShape(.capsule)
        }
        .buttonStyle(.plain)
        .accessibilityAddTraits(selected ? .isSelected : [])
    }
}

/// "30 min", "1h", "1h30", … "3h".
enum JiuJitsuDuration {
    static func label(_ minutes: Int) -> String {
        let hours = minutes / 60
        let rest = minutes % 60
        if hours == 0 { return "\(minutes) min" }
        return rest == 0 ? "\(hours)h" : "\(hours)h\(String(rest))"
    }
}
