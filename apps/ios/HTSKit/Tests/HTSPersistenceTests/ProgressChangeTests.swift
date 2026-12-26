import Foundation
import GRDB
import HTSDomain
import Testing

@testable import HTSPersistence

/// A habit mark or a jiu-jitsu log with the progress before and after it, read in the same transaction as the write
/// (docs/decisions/0048): nothing else can land between the two pictures.
extension ProgressServiceTests {
    @Test func markingTheSeventhDayReturnsBothPictures() async throws {
        let (database, athlete, _, _) = try await setUp()
        let today = LocalDate(t0, in: utc)
        let habit = try await habitDays(database, athlete, from: today.adding(days: -6), days: 6)
        let change = try #require(
            try await ProgressService(database).markHabit(
                athleteId: athlete.id, habitId: habit.id, on: today, done: true, today: today, now: t0))
        #expect(change.before.history.totalXp == 0)
        #expect(change.after.history.totalXp == 15)
        #expect(change.before.attributes[.vitality]?.xp == 0)
        #expect(change.after.attributes[.vitality]?.xp == 70)
        #expect(try await HabitRepository(database).days(habitId: habit.id).contains(today))
    }

    @Test func aMarkOutsideTodayAndYesterdayIsRefused() async throws {
        let (database, athlete, _, _) = try await setUp()
        let today = LocalDate(t0, in: utc)
        let habit = try await habitDays(database, athlete, from: today.adding(days: -6), days: 1)
        await #expect(throws: HabitError.notMarkable) {
            try await ProgressService(database).markHabit(
                athleteId: athlete.id, habitId: habit.id, on: today.adding(days: -2), done: true, today: today,
                now: t0)
        }
    }

    @Test func recordingJiuJitsuReturnsBothPictures() async throws {
        let (database, athlete, _, _) = try await setUp()
        let today = LocalDate(t0, in: utc)
        let result = try await ProgressService(database).recordJiuJitsu(
            athleteId: athlete.id, on: today, minutes: 180, today: today, now: t0)
        #expect(result.training.durationMinutes == 180)
        #expect(result.change?.before.history.level == 1)
        #expect(result.change?.after.history.level == 5)
        #expect(result.change?.after.attributes[.perception]?.xp == 720)
    }

    @Test func aRefusedJiuJitsuLogWritesNothing() async throws {
        let (database, athlete, _, _) = try await setUp()
        let today = LocalDate(t0, in: utc)
        await #expect(throws: JiuJitsuError.invalidDuration) {
            try await ProgressService(database).recordJiuJitsu(
                athleteId: athlete.id, on: today, minutes: 45, today: today, now: t0)
        }
        #expect(try await JiuJitsuRepository(database).trainings(athleteId: athlete.id).isEmpty)
    }

    /// The write is what matters: when the progress cannot be read, it is still saved and there is no change to show.
    @Test func aFailedPictureKeepsTheWrite() async throws {
        struct ReadFailed: Error {}
        let (database, athlete, _, _) = try await setUp()
        let today = LocalDate(t0, in: utc)
        let result = try await ProgressService(database).tracked(picture: { _ in throw ReadFailed() }) { db in
            try JiuJitsuRepository.record(athleteId: athlete.id, on: today, minutes: 60, today: today, now: self.t0, db)
        }
        #expect(result.change == nil)
        #expect(try await JiuJitsuRepository(database).trainings(athleteId: athlete.id).count == 1)
    }
}
