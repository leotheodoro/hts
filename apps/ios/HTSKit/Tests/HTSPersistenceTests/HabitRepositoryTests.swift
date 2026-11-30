import Foundation
import GRDB
import HTSDomain
import Testing

@testable import HTSPersistence

@Suite struct HabitRepositoryTests {
    let today = LocalDate("2026-11-29")!
    let now = Date(timeIntervalSince1970: 1_800_000_000)

    func setUp() async throws -> (AppDatabase, Athlete, HabitRepository) {
        let database = try AppDatabase.inMemory()
        let athlete = try await AthleteRepository(database).ensureLocalAthlete(displayName: "Leo")
        return (database, athlete, HabitRepository(database))
    }

    func liveChecks(_ database: AppDatabase, _ habitId: UUID) async throws -> Int {
        try await database.writer.read { db in
            try HabitCheck.filter(Column("habit_id") == habitId.sql).filter(Column("deleted_at") == nil).fetchCount(db)
        }
    }

    func totalChecks(_ database: AppDatabase) async throws -> Int {
        try await database.writer.read { db in try HabitCheck.fetchCount(db) }
    }

    @Test func createsUpToFive() async throws {
        let (_, athlete, repo) = try await setUp()
        var first: Habit?
        for index in 1...5 {
            let habit = try await repo.create(athleteId: athlete.id, name: "H\(index)", now: now)
            first = first ?? habit
        }
        await #expect(throws: HabitError.limitReached) {
            _ = try await repo.create(athleteId: athlete.id, name: "H6", now: now)
        }
        try await repo.delete(first!.id, now: now)
        _ = try await repo.create(athleteId: athlete.id, name: "H6", now: now)
    }

    @Test func rejectsBlankOrLongName() async throws {
        let (_, athlete, repo) = try await setUp()
        await #expect(throws: HabitError.invalidName) {
            _ = try await repo.create(athleteId: athlete.id, name: "  ", now: now)
        }
        await #expect(throws: HabitError.invalidName) {
            _ = try await repo.create(athleteId: athlete.id, name: String(repeating: "a", count: 41), now: now)
        }
        let habit = try await repo.create(athleteId: athlete.id, name: "  Creatina ", now: now)
        #expect(habit.name == "Creatina")
    }

    @Test func remarkReusesRow() async throws {
        let (database, athlete, repo) = try await setUp()
        let habit = try await repo.create(athleteId: athlete.id, name: "Creatina", now: now)
        try await repo.setDone(habitId: habit.id, on: today, done: true, today: today, now: now)
        try await repo.setDone(habitId: habit.id, on: today, done: false, today: today, now: now)
        #expect(try await liveChecks(database, habit.id) == 0)
        try await repo.setDone(habitId: habit.id, on: today, done: true, today: today, now: now)
        #expect(try await totalChecks(database) == 1)
        #expect(try await liveChecks(database, habit.id) == 1)
        #expect(try await repo.days(habitId: habit.id) == [today])
    }

    @Test func unmarkClearsDuplicates() async throws {
        let (database, athlete, repo) = try await setUp()
        let habit = try await repo.create(athleteId: athlete.id, name: "Creatina", now: now)
        try await database.writer.write { [now] db in
            for _ in 0..<2 {
                try HabitCheck(
                    id: UUIDv7.make(), athleteId: athlete.id, habitId: habit.id, localDate: today, createdAt: now
                ).insert(db)
            }
        }
        #expect(try await liveChecks(database, habit.id) == 2)
        try await repo.setDone(habitId: habit.id, on: today, done: false, today: today, now: now)
        #expect(try await liveChecks(database, habit.id) == 0)
    }

    @Test func onlyTodayAndYesterday() async throws {
        let (_, athlete, repo) = try await setUp()
        let habit = try await repo.create(athleteId: athlete.id, name: "Creatina", now: now)
        await #expect(throws: HabitError.notMarkable) {
            try await repo.setDone(habitId: habit.id, on: today.adding(days: -2), done: true, today: today, now: now)
        }
        try await repo.setDone(habitId: habit.id, on: today.adding(days: -1), done: true, today: today, now: now)
    }

    @Test func deletedHabitKeepsChecks() async throws {
        let (_, athlete, repo) = try await setUp()
        let habit = try await repo.create(athleteId: athlete.id, name: "Creatina", now: now)
        try await repo.setDone(habitId: habit.id, on: today, done: true, today: today, now: now)
        try await repo.delete(habit.id, now: now)
        #expect(try await repo.active(athleteId: athlete.id, today: today).isEmpty)
        #expect(
            try await repo.allCheckDays(athleteId: athlete.id) == [HabitCheckDay(habitId: habit.id, localDate: today)])
        await #expect(throws: HabitError.notMarkable) {
            try await repo.setDone(habitId: habit.id, on: today, done: true, today: today, now: now)
        }
    }

    @Test func renameTrimsAndValidates() async throws {
        let (_, athlete, repo) = try await setUp()
        let habit = try await repo.create(athleteId: athlete.id, name: "Creatina", now: now)
        try await repo.rename(habit.id, name: " Água ", now: now)
        #expect(try await repo.active(athleteId: athlete.id, today: today).first?.habit.name == "Água")
        await #expect(throws: HabitError.invalidName) { try await repo.rename(habit.id, name: " ", now: now) }
        try await repo.rename(UUIDv7.make(), name: "X", now: now)
    }

    @Test func summary() async throws {
        let (_, athlete, repo) = try await setUp()
        let habit = try await repo.create(athleteId: athlete.id, name: "Creatina", now: now)
        for offset in 1...34 {
            let day = today.adding(days: -offset)
            try await repo.setDone(habitId: habit.id, on: day, done: true, today: day, now: now)
        }
        let summary = try #require(try await repo.active(athleteId: athlete.id, today: today).first)
        #expect(!summary.doneToday)
        #expect(summary.streak.current == 34)
        #expect(summary.multiplied)
        #expect(summary.daysToNextXP == 1)
    }
}
