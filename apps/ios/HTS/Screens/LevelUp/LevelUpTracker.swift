import Foundation
import HTSDomain
import HTSPersistence

/// Reads the progress before and after a write, to tell whether it made the athlete level up (docs/decisions/0048).
struct LevelUpTracker {
    /// The progress at one moment.
    struct Picture {
        let history: ProgressHistory
        let attributes: [Attribute: AttributeLevel]
    }

    private let read: () async throws -> Picture

    init(database: AppDatabase, athleteId: UUID) {
        self.init {
            let service = ProgressService(database)
            return Picture(
                history: try await service.history(athleteId: athleteId).history,
                attributes: try await service.attributeLevels(athleteId: athleteId))
        }
    }

    /// With another way to read the progress (tests).
    init(read: @escaping () async throws -> Picture) {
        self.read = read
    }

    /// Runs `write` between two reads of the progress. What `write` throws is rethrown; a failed read only skips
    /// the level-up, because the write is what matters.
    func around(_ write: () async throws -> Void) async rethrows -> LevelUp? {
        let before = try? await read()
        try await write()
        guard let before, let after = try? await read() else { return nil }
        return LevelUp(
            before: before.history, after: after.history, attributesBefore: before.attributes,
            attributesAfter: after.attributes)
    }
}

extension LevelUp {
    /// The level-up of a finished workout, if it had one: the completion already holds both pictures.
    init?(completion: ProgressService.Completion) {
        self.init(
            before: completion.before, after: completion.after, attributesBefore: completion.attributesBefore,
            attributesAfter: completion.attributesAfter)
    }
}
