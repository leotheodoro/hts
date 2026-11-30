import Foundation
import GRDB
import HTSDomain
import Testing

@testable import HTSPersistence

/// Habit XP in the progress and the DIS level (spec 2026-11-29 habits).
extension ProgressServiceTests {
    /// Marks `days` consecutive days from `first`, straight in the database.
    @discardableResult
    func habitDays(_ database: AppDatabase, _ athlete: Athlete, from first: LocalDate, days: Int) async throws -> Habit
    {
        let habit = try await HabitRepository(database).create(athleteId: athlete.id, name: "Ler", now: t0)
        try await database.writer.write { db in
            for offset in 0..<days {
                try HabitCheck(
                    id: UUIDv7.make(at: t0), athleteId: athlete.id, habitId: habit.id,
                    localDate: first.adding(days: offset), createdAt: t0
                ).insert(db)
            }
        }
        return habit
    }

    /// Seven days that close a cycle on the day before the first workout's day.
    var cycleFirstDay: LocalDate { LocalDate(t0, in: utc).adding(days: -10) }
    var cycleDay: LocalDate { cycleFirstDay.adding(days: 6) }

    func startOfDay(_ date: LocalDate) -> Date {
        Calendar.current.date(from: DateComponents(year: date.year, month: date.month, day: date.day))!
    }

    @Test func aCycleAddsToTheTotalAndToDiscipline() async throws {
        let (database, athlete, _, _) = try await setUp()
        try await habitDays(database, athlete, from: cycleFirstDay, days: 7)
        let service = ProgressService(database)
        #expect(try await service.history(athleteId: athlete.id).history.totalXp == 15)
        let discipline = try await service.discipline(athleteId: athlete.id)
        #expect(discipline.xp == 70)
        #expect(discipline.level == Progression().level(forXP: 70))
    }

    @Test func disciplineAsOfCountsOnlyDaysThatStartedBefore() async throws {
        let (database, athlete, _, _) = try await setUp()
        try await habitDays(database, athlete, from: cycleFirstDay, days: 7)
        let service = ProgressService(database)
        #expect(try await service.discipline(athleteId: athlete.id, asOf: startOfDay(cycleDay)).xp == 0)
        let next = startOfDay(cycleDay.adding(days: 1))
        #expect(try await service.discipline(athleteId: athlete.id, asOf: next).xp == 70)
    }

    @Test func deletingTheHabitKeepsItsXp() async throws {
        let (database, athlete, _, _) = try await setUp()
        let habit = try await habitDays(database, athlete, from: cycleFirstDay, days: 7)
        try await HabitRepository(database).delete(habit.id, now: t0)
        let service = ProgressService(database)
        #expect(try await service.history(athleteId: athlete.id).history.totalXp == 15)
        #expect(try await service.discipline(athleteId: athlete.id).xp == 70)
    }

    @Test func completionKeepsEarlierHabitXpOnBothSides() async throws {
        let (database, athlete, _, plans) = try await setUp()
        try await habitDays(database, athlete, from: cycleFirstDay, days: 7)
        let session = try await workout(database, plans[0], kg: 60, day: 0)
        let completion = try #require(try await ProgressService(database).completion(sessionId: session.id))
        #expect(completion.before.totalXp == 15)
        #expect(completion.after.totalXp - completion.before.totalXp == completion.progress.xp)
    }

    @Test func completionLeavesOutHabitXpOfLaterDays() async throws {
        let (database, athlete, _, plans) = try await setUp()
        try await habitDays(database, athlete, from: LocalDate(t0, in: utc).adding(days: 3), days: 7)
        let session = try await workout(database, plans[0], kg: 60, day: 0)
        let completion = try #require(try await ProgressService(database).completion(sessionId: session.id))
        #expect(completion.before.totalXp == 0)
        #expect(completion.after.totalXp == completion.progress.xp)
    }
}
