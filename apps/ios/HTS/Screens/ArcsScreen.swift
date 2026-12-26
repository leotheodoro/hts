import HTSDesign
import HTSDomain
import HTSPersistence
import SwiftUI

struct ArcsScreen: View {
    @Environment(AppModel.self) private var app
    @State private var model: ArcsModel?
    /// SEMPRE DISPONÍVEL is an accordion, closed by default (#206).
    @State private var showsFreeArcs = UserDefaults.standard.bool(forKey: "HTSOpenFreeArcs")

    /// Target of `ArcFormSheet`. The form is kept for later but hidden: arcs are loaded from the starter plan for
    /// now, and the app only shows them (#64).
    enum EditTarget: Identifiable {
        case new
        case arc(UUID)
        var id: String {
            switch self {
            case .new: "new"
            case .arc(let id): id.uuidString
            }
        }
    }

    var body: some View {
        ScreenScaffold(title: "Arcos") {
            if let model {
                content(model)
            }
        }
        .task(id: "\(app.athlete?.id.uuidString ?? "")-\(app.dataVersion)") {
            guard let database = app.database, let athlete = app.athlete else { return }
            let model = ArcsModel(database: database, athleteId: athlete.id)
            await model.load()
            self.model = model
        }
    }

    @ViewBuilder private func content(_ model: ArcsModel) -> some View {
        if model.seasons.isEmpty && model.freeArcs.isEmpty {
            PlaceholderCard(label: "Temporadas", text: "Nenhum arco ainda.")
        } else if !model.seasons.isEmpty && model.activeSeason == nil {
            PlaceholderCard(label: "Temporada", text: "Nenhuma temporada ativa.")
        }
        // Only the active season shows (docs/decisions/0042).
        ForEach(model.seasons.filter(\.season.active)) { entry in
            VStack(alignment: .leading, spacing: HTSSpacing.space3) {
                Text(verbatim: entry.season.name).htsTextStyle(.label).foregroundStyle(Color.hts.secondary)
                ForEach(entry.summaries) { summary in
                    NavigationLink(value: Route.arc(summary.arc.id)) {
                        ArcRow(
                            summary: summary,
                            eve: summary.arc.kind == .special && (model.battle?.isEve(.today) ?? false))
                    }
                    .buttonStyle(.plain)
                }
            }
        }
        if !model.freeArcs.isEmpty {
            VStack(alignment: .leading, spacing: HTSSpacing.space3) {
                Button {
                    withAnimation(.easeOut(duration: 0.2)) { showsFreeArcs.toggle() }
                } label: {
                    HStack {
                        Text("Sempre disponível").htsTextStyle(.label)
                        Spacer()
                        Image(systemName: "chevron.down")
                            .rotationEffect(.degrees(showsFreeArcs ? 180 : 0))
                            .accessibilityHidden(true)
                    }
                    .foregroundStyle(Color.hts.secondary)
                    .frame(minHeight: 44)
                    .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .accessibilityValue(Text(showsFreeArcs ? "Aberto" : "Fechado"))
                if showsFreeArcs {
                    ForEach(model.freeArcs) { summary in
                        NavigationLink(value: Route.arc(summary.arc.id)) { ArcRow(summary: summary) }
                            .buttonStyle(.plain)
                    }
                }
            }
        }
        if let error = model.error {
            Text(verbatim: error).htsTextStyle(.caption).foregroundStyle(Color.hts.danger)
        }
    }
}

struct ArcRow: View {
    let summary: ArcService.Summary
    /// The special arc in the week of the nearest championship.
    var eve = false

    /// Paused until the athlete resumes it (#222): PAUSADO, never ATRASADO.
    private var paused: Bool { summary.arc.status == .current && summary.schedule.isPaused }

    private var overdue: Bool {
        summary.arc.status == .current
            && summary.schedule.isOverdue(today: .today, completedSessions: summary.completedSessions)
    }

    private var isCurrent: Bool { summary.arc.status == .current && summary.arc.kind != .filler }
    private var isLocked: Bool {
        summary.arc.status == .queued && summary.arc.kind != .filler && !summary.isOpen
    }

    var body: some View {
        HTSCard(border: isCurrent ? Color.hts.lineStrong : Color.hts.line) {
            HStack(spacing: HTSSpacing.space4) {
                if summary.arc.kind != .filler { ring }
                VStack(alignment: .leading, spacing: HTSSpacing.space1) {
                    Text(verbatim: summary.arc.name).htsTextStyle(.uiSection)
                    Group {
                        if summary.arc.kind == .filler {
                            Text(subtitle)
                        } else {
                            Text(
                                "\(Text(statusLabel).foregroundStyle(isCurrent ? Color.hts.primary : Color.hts.secondary)) · \(Text(subtitle))"
                            )
                        }
                    }
                    .htsTextStyle(.caption).foregroundStyle(Color.hts.secondary)
                }
                Spacer(minLength: 0)
                Chevron()
            }
        }
        .opacity(isLocked ? HTSOpacity.next : 1)
        .accessibilityElement(children: .combine)
    }

    /// Sessions done in the arc; a check once completed and a lock while it waits.
    private var ring: some View {
        let total = summary.schedule.totalSessions ?? 0
        let completed = summary.arc.status == .completed
        return HTSRing(value: completed ? 1 : Double(summary.completedSessions) / Double(max(total, 1)), size: 52) {
            if completed {
                Image(systemName: "checkmark").font(.hts(.bodyStrong))
            } else if isLocked {
                Image(systemName: "lock.fill").font(.hts(.label)).foregroundStyle(Color.hts.secondary)
            } else {
                Text(verbatim: "\(summary.completedSessions)").htsTextStyle(.bodyStrong)
            }
        }
    }

    private var statusLabel: LocalizedStringKey {
        if summary.arc.kind == .filler { return "Sempre disponível" }
        if eve { return "Véspera" }
        if paused { return "Pausado" }
        if overdue { return "Atrasado" }
        if summary.isOpen { return "Disponível" }
        switch summary.arc.status {
        case .current: return "Atual"
        case .queued: return "Bloqueado"
        case .completed: return "Concluído"
        }
    }

    private var subtitle: LocalizedStringKey {
        if let total = summary.schedule.totalSessions { return "\(summary.completedSessions) de \(total) treinos" }
        return "\(summary.schedule.weeklyGoal) treinos"
    }
}
