import Foundation
import HTSDomain
import HTSPersistence

/// Reads the progress before and after a write, to tell whether it made the athlete level up (docs/decisions/0048).
struct LevelUpTracker {
    private struct Picture {
        let history: ProgressHistory
        let attributes: [Attribute: AttributeLevel]
    }

    let database: AppDatabase
    let athleteId: UUID

    /// Runs `write` between two reads of the progress. What `write` throws is rethrown; a failed read only skips
    /// the level-up, because the write is what matters.
    func around(_ write: () async throws -> Void) async rethrows -> LevelUp? {
        let before = await picture()
        try await write()
        guard let before, let after = await picture() else { return nil }
        return LevelUp(
            before: before.history, after: after.history, attributesBefore: before.attributes,
            attributesAfter: after.attributes)
    }

    private func picture() async -> Picture? {
        let service = ProgressService(database)
        guard let history = try? await service.history(athleteId: athleteId).history,
            let attributes = try? await service.attributeLevels(athleteId: athleteId)
        else { return nil }
        return Picture(history: history, attributes: attributes)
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
