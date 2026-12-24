import Foundation

/// An imported activity (Garmin) as progress sees it. Mirrors `HistoryActivity` in packages/progression. Linked
/// ones overlap an HTS workout and give no XP of their own.
public struct HistoryActivity: Hashable, Sendable, Decodable {
    public let activityType: String
    public let durationSeconds: Int
    public let linked: Bool

    public init(activityType: String, durationSeconds: Int, linked: Bool) {
        self.activityType = activityType
        self.durationSeconds = durationSeconds
        self.linked = linked
    }
}

/// What an activity gives. Mirrors `ActivityXp`.
public struct ActivityXP: Hashable, Sendable, Decodable {
    /// Whole minutes that count, up to the cap.
    public let minutes: Int
    public let xp: Int
    /// What each of the five attributes gets; 0 when nothing.
    public let attributes: [Attribute: Int]

    public init(minutes: Int, xp: Int, attributes: [Attribute: Int]) {
        self.minutes = minutes
        self.xp = xp
        self.attributes = attributes
    }
}

extension Progression {
    /// Only time counts, up to `maxMinutes`. The attribute base is `attributeXp` every `minutesPerAttributeXp`
    /// minutes, rounded half up; each attribute gets floor((base × weight + 5) / 10) with the weights of the type's
    /// stimuli. Must match `activityXp` in packages/progression; both run packages/fixtures/activity-xp.json.
    public func activityXP(activityType: String, durationSeconds: Int) -> ActivityXP {
        let activity = rules.activity
        let minutes = min(max(durationSeconds, 0) / 60, activity.maxMinutes)
        let base = Int((Double(minutes * activity.attributeXp) / Double(activity.minutesPerAttributeXp)).rounded())
        let weights = stimulusWeights(activity.stimuli[activityType] ?? [])
        return ActivityXP(
            minutes: minutes, xp: minutes * activity.xpPerMinute,
            attributes: weights.mapValues { (base * $0 + 5) / 10 })
    }

    /// Linked when the activity overlaps HTS workouts for more than half of its duration (spec 2026-10-31).
    /// Workouts do not overlap each other. Must match `isActivityLinked`; both run activity-link.json.
    public func isActivityLinked(
        startedAt: Date, durationSeconds: Int, sessions: [(startedAt: Date, finishedAt: Date)]
    ) -> Bool {
        guard durationSeconds > 0 else { return false }
        let end = startedAt.addingTimeInterval(TimeInterval(durationSeconds))
        var overlap: TimeInterval = 0
        for session in sessions {
            let from = max(startedAt, session.startedAt)
            let to = min(end, session.finishedAt)
            if to > from { overlap += to.timeIntervalSince(from) }
        }
        return 2 * overlap > TimeInterval(durationSeconds)
    }
}
