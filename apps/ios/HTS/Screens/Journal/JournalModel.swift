import Foundation
import HTSDomain
import HTSPersistence
import Observation

/// Journal: totals, records per exercise and the sessions, newest first.
@MainActor
@Observable
final class JournalModel {
    struct Entry: Identifiable {
        let session: Session
        let progress: SessionProgress
        /// TR number (position among all sessions).
        let number: Int
        var id: UUID { session.id }
    }

    /// One line of the journal: a workout, an activity imported from Garmin (spec 2026-10-31) or a jiu-jitsu log
    /// (spec 2026-11-30).
    enum Item: Identifiable {
        case session(Entry)
        case activity(ProgressService.ActivityEntry)
        case jiuJitsu(JiuJitsuTraining)

        var id: UUID {
            switch self {
            case .session(let entry): entry.session.id
            case .activity(let entry): entry.activity.id
            case .jiuJitsu(let training): training.id
            }
        }

        var startedAt: Date {
            switch self {
            case .session(let entry): entry.session.startedAt
            case .activity(let entry): entry.activity.startedAt
            // A log has a day, not a time: it sorts at the local midnight of that day.
            case .jiuJitsu(let training): training.localDate.date
            }
        }
    }

    private(set) var entries: [Entry] = []
    /// Workouts and unlinked activities, newest first.
    private(set) var items: [Item] = []
    /// Activities recorded inside a workout, by the workout's id: they show in its detail, not as items.
    private(set) var linkedActivities: [UUID: [ImportedActivity]] = [:]
    private(set) var records: [ProgressService.Record] = []
    private(set) var totalSets = 0
    private(set) var totalVolume: Decimal = 0

    let database: AppDatabase
    private let athleteId: UUID

    init(database: AppDatabase, athleteId: UUID) {
        self.database = database
        self.athleteId = athleteId
    }

    func load() async {
        guard let (sessions, history) = try? await ProgressService(database).history(athleteId: athleteId) else {
            return
        }
        entries = zip(sessions, history.sessions).enumerated()
            .map { Entry(session: $1.0, progress: $1.1, number: $0 + 1) }
            .reversed()
        let activities = (try? await ProgressService(database).activities(athleteId: athleteId)) ?? []
        linkedActivities = Dictionary(
            grouping: activities.filter { $0.linkedSessionId != nil }, by: { $0.linkedSessionId! }
        ).mapValues { $0.map(\.activity) }
        let jiuJitsu = (try? await JiuJitsuRepository(database).trainings(athleteId: athleteId)) ?? []
        let merged =
            entries.map(Item.session) + activities.filter { $0.linkedSessionId == nil }.map(Item.activity)
            + jiuJitsu.map(Item.jiuJitsu)
        // Stable: two logs of the same day keep the repository's newest-first order.
        items = merged.enumerated()
            .sorted {
                $0.element.startedAt != $1.element.startedAt
                    ? $0.element.startedAt > $1.element.startedAt : $0.offset < $1.offset
            }
            .map(\.element)
        // The totals stay about the HTS workouts.
        totalSets = history.sessions.reduce(0) { $0 + $1.completedSets }
        totalVolume = history.sessions.reduce(0) { $0 + $1.volumeKg }
        records = (try? await ProgressService(database).records(athleteId: athleteId)) ?? []
    }

    /// Soft delete; XP, records, streak and numbering recompute from what is left.
    /// Fixes kg and reps of a set of a finished workout (#197); records, XP and totals follow on reload.
    func correct(_ set: LoggedSet, weightKg: Decimal?, reps: Int?) async {
        try? await SessionRepository(database).correct(setId: set.id, weightKg: weightKg, reps: reps)
        await load()
    }

    /// Soft-deletes a jiu-jitsu log and reloads. Returns whether it was deleted.
    func delete(_ training: JiuJitsuTraining) async -> Bool {
        do {
            try await JiuJitsuRepository(database).delete(training.id)
        } catch {
            return false
        }
        await load()
        return true
    }

    func delete(_ session: Session) async {
        try? await SessionRepository(database).delete(sessionId: session.id)
        await load()
    }
}

extension LoggedSet {
    /// "062.5 KG × 06": data style of the design system, zero padded.
    static func plate(kg: Decimal, reps: Int?) -> String {
        let value = NSDecimalNumber(decimal: kg).doubleValue
        let kgText = String(format: "%05.1f", value)
        return reps.map { "\(kgText) KG × \(String(format: "%02d", $0))" } ?? "\(kgText) KG"
    }
}
