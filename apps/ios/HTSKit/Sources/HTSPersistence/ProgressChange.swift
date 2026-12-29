import Foundation
import GRDB
import HTSDomain

/// The progress before and after one write of the athlete, read in the same transaction as the write
/// (docs/decisions/0048): a sync or an import cannot land between the two pictures and be taken for its effect.
extension ProgressService {
    /// The progress at one moment.
    public struct Picture: Hashable, Sendable {
        public let history: ProgressHistory
        public let attributes: [Attribute: AttributeLevel]
    }

    public struct Change: Hashable, Sendable {
        public let before: Picture
        public let after: Picture
    }

    /// Marks or unmarks a habit day (`HabitRepository.setDone`). The change is nil when the progress could not be
    /// read; the mark is saved all the same.
    @discardableResult
    public func markHabit(
        athleteId: UUID, habitId: UUID, on day: LocalDate, done: Bool, today: LocalDate, now: Date = .now
    ) async throws -> Change? {
        try await tracked(athleteId: athleteId) { db in
            try HabitRepository.setDone(habitId: habitId, on: day, done: done, today: today, now: now, db)
        }.change
    }

    /// Sets what was done with a meal on a day (`MealRepository.mark`). The change is nil when the progress could not
    /// be read; the mark is saved all the same.
    @discardableResult
    public func markMeal(
        athleteId: UUID, mealId: UUID, on day: LocalDate, as state: MealState, today: LocalDate, now: Date = .now
    ) async throws -> Change? {
        try await tracked(athleteId: athleteId) { db in
            try MealRepository.mark(mealId: mealId, on: day, as: state, today: today, now: now, db)
        }.change
    }

    /// Logs a jiu-jitsu class (`JiuJitsuRepository.record`). The change is nil when the progress could not be read;
    /// the log is saved all the same.
    public func recordJiuJitsu(
        athleteId: UUID, on day: LocalDate, minutes: Int, today: LocalDate, now: Date = .now
    ) async throws -> (training: JiuJitsuTraining, change: Change?) {
        let result = try await tracked(athleteId: athleteId) { db in
            try JiuJitsuRepository.record(athleteId: athleteId, on: day, minutes: minutes, today: today, now: now, db)
        }
        return (result.value, result.change)
    }

    func tracked<Value: Sendable>(
        athleteId: UUID, _ write: @escaping @Sendable (Database) throws -> Value
    ) async throws -> (value: Value, change: Change?) {
        try await tracked(
            picture: { db in
                Picture(
                    history: try history(athleteId: athleteId, db).history,
                    attributes: try attributeLevels(athleteId: athleteId, db))
            }, write)
    }

    /// Runs `write` between two pictures, all in one transaction. What `write` throws is rethrown and nothing is
    /// saved; a picture that fails only drops the change, because the write is what matters.
    func tracked<Value: Sendable>(
        picture: @escaping @Sendable (Database) throws -> Picture,
        _ write: @escaping @Sendable (Database) throws -> Value
    ) async throws -> (value: Value, change: Change?) {
        try await database.writer.write { db in
            let before = try? picture(db)
            let value = try write(db)
            guard let before, let after = try? picture(db) else { return (value, nil) }
            return (value, Change(before: before, after: after))
        }
    }
}
