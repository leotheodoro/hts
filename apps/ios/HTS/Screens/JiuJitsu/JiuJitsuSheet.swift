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
            .background(Color.hts.black)
            .navigationTitle("Treino de jiu-jitsu")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                if levelUp == nil {
                    ToolbarItem(placement: .cancellationAction) {
                        Button("Cancelar") { dismiss() }.tint(Color.hts.bone)
                    }
                }
            }
        }
        .preferredColorScheme(.dark)
        .presentationDetents([.large])
    }

    @ViewBuilder private var form: some View {
        HTSStepper(
            "DURAÇÃO", value: $minutes, in: rules.blockMinutes...rules.maxMinutes, step: rules.blockMinutes,
            format: JiuJitsuDuration.label)
        VStack(alignment: .leading, spacing: HTSSpacing.space3) {
            Text("DIA").htsTextStyle(.label).foregroundStyle(Color.hts.grey)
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
            .htsTextStyle(.dataSm).monospacedDigit().foregroundStyle(Color.hts.greyApp)
        if failed {
            Text("Não foi possível registrar o treino.").htsTextStyle(.caption)
                .foregroundStyle(Color.hts.redText)
        }
        // Bone, never blood: logging jiu-jitsu is not the screen's main action (spec 2026-11-30).
        HTSButton("Registrar treino", kind: .ghost) { Task { await save() } }
            .disabled(saving)
    }

    private func levelUpView(_ levelUp: JiuJitsuLevelUp) -> some View {
        VStack(alignment: .leading, spacing: HTSSpacing.space5) {
            // A completed lap (ADR 0041): "PRESTÍGIO" with the new stars, back to Recruta.
            if let prestige = levelUp.prestige {
                HStack(spacing: HTSSpacing.space3) {
                    Text("PRESTÍGIO").htsTextStyle(.label).foregroundStyle(Color.hts.grey).accessibilityHidden(true)
                    PrestigeStars(count: prestige, style: .uiSection)
                }
            }
            HStack(spacing: HTSSpacing.space4) {
                if let rank = levelUp.rank { RankBadge(rank: rank) }
                VStack(alignment: .leading, spacing: HTSSpacing.space1) {
                    Text("NÍVEL \(levelUp.level)").htsTextStyle(.uiSection).monospacedDigit()
                        .foregroundStyle(Color.hts.bone)
                    if let rank = levelUp.rank {
                        Text(verbatim: rank.name.uppercased()).htsTextStyle(.label).foregroundStyle(Color.hts.grey)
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
                .htsTextStyle(.label).monospacedDigit()
                .lineLimit(1).minimumScaleFactor(0.8)
                .foregroundStyle(selected ? Color.hts.oliveInk : Color.hts.greyApp)
                .frame(maxWidth: .infinity, minHeight: 44)
                .background(selected ? Color.hts.olive : Color.clear)
                .overlay(Rectangle().strokeBorder(selected ? Color.clear : Color.hts.line, lineWidth: HTSStroke.hair))
                .contentShape(Rectangle())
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
        return rest == 0 ? "\(hours)h" : "\(hours)h\(String(format: "%02d", rest))"
    }
}
