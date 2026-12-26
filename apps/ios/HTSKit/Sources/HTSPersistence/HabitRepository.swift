import Foundation
import GRDB
import HTSDomain

public enum HabitError: Error, Equatable {
    case limitReached
    case invalidName
    case notMarkable
}

/// A habit with what the Habits screen shows.
public struct HabitSummary: Hashable, Sendable, Identifiable {
    public let habit: Habit
    public let doneToday: Bool
    public let streak: HabitStreak
    /// The current streak already earns the multiplied cycle.
    public let multiplied: Bool
    /// Days until the streak closes its next cycle.
    public let daysToNextXP: Int
    public var id: UUID { habit.id }
}

/// Habits and their daily checks (docs/superpowers/specs/2026-11-29-habits-design.md).
public struct HabitRepository: Sendable {
    /// Longest habit name, in characters, after trimming.
    public static let maxNameLength = 40

    private let database: AppDatabase

    public init(_ database: AppDatabase) {
        self.database = database
    }

    /// Live habits by creation, with today's mark and streak.
    public func active(athleteId: UUID, today: LocalDate) async throws -> [HabitSummary] {
        let progression = Progression()
        let rules = progression.rules.habit
        return try await database.writer.read { db in
            let habits = try Habit.filter(Columns.athleteId == athleteId.sql).filter(Columns.deletedAt == nil)
                .order(Columns.createdAt, Columns.id).fetchAll(db)
            return try habits.map { habit in
                let dates = try Self.liveDays(habitId: habit.id, db)
                let streak = progression.habitStreak(Array(dates), today: today)
                return HabitSummary(
                    habit: habit, doneToday: dates.contains(today), streak: streak,
                    multiplied: streak.current >= rules.multiplierFromDay,
                    daysToNextXP: rules.cycleDays - streak.current % rules.cycleDays)
            }
        }
    }

    public func create(athleteId: UUID, name: String, now: Date = .now) async throws -> Habit {
        let name = try Self.validName(name)
        let limit = Progression().rules.habit.maxActive
        return try await database.writer.write { db in
            let count = try Habit.filter(Columns.athleteId == athleteId.sql).filter(Columns.deletedAt == nil)
                .fetchCount(db)
            guard count < limit else { throw HabitError.limitReached }
            let habit = Habit(id: UUIDv7.make(at: now), athleteId: athleteId, name: name, createdAt: now)
            try habit.insert(db)
            return habit
        }
    }

    /// Renames a live habit; a missing one is ignored.
    public func rename(_ id: UUID, name: String, now: Date = .now) async throws {
        let name = try Self.validName(name)
        try await database.writer.write { db in
            guard var habit = try Self.live(id, db) else { return }
            habit.name = name
            habit.updatedAt = now.roundedToMilliseconds
            try habit.update(db)
        }
    }

    /// Soft-deletes the habit; its checks stay and keep counting for XP.
    public func delete(_ id: UUID, now: Date = .now) async throws {
        try await database.writer.write { db in
            guard var habit = try Self.live(id, db) else { return }
            habit.deletedAt = now.roundedToMilliseconds
            habit.updatedAt = now.roundedToMilliseconds
            try habit.update(db)
        }
    }

    /// Marks or unmarks `day`, which must be `today` or the day before.
    public func setDone(habitId: UUID, on day: LocalDate, done: Bool, today: LocalDate, now: Date = .now) async throws {
        try await database.writer.write { db in
            try Self.setDone(habitId: habitId, on: day, done: done, today: today, now: now, db)
        }
    }

    /// The write of `setDone`, inside a transaction the caller owns.
    static func setDone(
        habitId: UUID, on day: LocalDate, done: Bool, today: LocalDate, now: Date, _ db: Database
    ) throws {
        guard day == today || day == today.adding(days: -1) else { throw HabitError.notMarkable }
        let stamp = now.roundedToMilliseconds
        guard let habit = try Self.live(habitId, db) else { throw HabitError.notMarkable }
        let rows = try HabitCheck.filter(Column("habit_id") == habitId.sql)
            .filter(Column("local_date") == day.description).order(Columns.createdAt, Columns.id).fetchAll(db)
        let live = rows.filter { $0.deletedAt == nil }
        if done {
            guard live.isEmpty else { return }
            if var row = rows.first {
                row.deletedAt = nil
                row.updatedAt = stamp
                try row.update(db)
            } else {
                try HabitCheck(
                    id: UUIDv7.make(at: now), athleteId: habit.athleteId, habitId: habitId, localDate: day,
                    createdAt: now
                ).insert(db)
            }
        } else {
            for var row in live {
                row.deletedAt = stamp
                row.updatedAt = stamp
                try row.update(db)
            }
        }
    }

    /// Days with a live mark.
    public func days(habitId: UUID) async throws -> Set<LocalDate> {
        try await database.writer.read { db in try Self.liveDays(habitId: habitId, db) }
    }

    /// Every live mark of the athlete, including those of deleted habits (the XP keeps them).
    public func allCheckDays(athleteId: UUID) async throws -> [HabitCheckDay] {
        try await database.writer.read { db in try Self.checkDays(athleteId: athleteId, db) }
    }

    static func checkDays(athleteId: UUID, _ db: Database) throws -> [HabitCheckDay] {
        try HabitCheck.filter(Columns.athleteId == athleteId.sql).filter(Columns.deletedAt == nil)
            .order(Column("local_date"), Columns.id).fetchAll(db)
            .map { HabitCheckDay(habitId: $0.habitId, localDate: $0.localDate) }
    }

    private static func validName(_ name: String) throws -> String {
        let trimmed = name.trimmingCharacters(in: .whitespacesAndNewlines)
        guard (1...maxNameLength).contains(trimmed.count) else { throw HabitError.invalidName }
        return trimmed
    }

    private static func live(_ id: UUID, _ db: Database) throws -> Habit? {
        try Habit.filter(Columns.id == id.sql).filter(Columns.deletedAt == nil).fetchOne(db)
    }

    private static func liveDays(habitId: UUID, _ db: Database) throws -> Set<LocalDate> {
        Set(
            try HabitCheck.filter(Column("habit_id") == habitId.sql).filter(Columns.deletedAt == nil).fetchAll(db)
                .map(\.localDate))
    }
}
