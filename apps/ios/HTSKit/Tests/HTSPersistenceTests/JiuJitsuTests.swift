import Foundation
import HTSDomain
import Testing

@testable import HTSPersistence

/// Manual jiu-jitsu logs and what they give (docs/decisions/0040).
extension ProgressServiceTests {
    var today: LocalDate { LocalDate(t0, in: utc) }

    @Test func recordsValidDurations() async throws {
        let (database, athlete, _, _) = try await setUp()
        let repository = JiuJitsuRepository(database)
        for minutes in [30, 90, 180] {
            let training = try await repository.record(
                athleteId: athlete.id, on: today, minutes: minutes, today: today, now: t0)
            #expect(training.durationMinutes == minutes)
        }
        for minutes in [0, 45, 210] {
            await #expect(throws: JiuJitsuError.invalidDuration) {
                try await repository.record(athleteId: athlete.id, on: today, minutes: minutes, today: today, now: t0)
            }
        }
        #expect(try await repository.trainings(athleteId: athlete.id).count == 3)
    }

    @Test func recordsWithinWindow() async throws {
        let (database, athlete, _, _) = try await setUp()
        let repository = JiuJitsuRepository(database)
        for day in [today, today.adding(days: -7)] {
            _ = try await repository.record(athleteId: athlete.id, on: day, minutes: 60, today: today, now: t0)
        }
        for day in [today.adding(days: -8), today.adding(days: 1)] {
            await #expect(throws: JiuJitsuError.invalidDay) {
                try await repository.record(athleteId: athlete.id, on: day, minutes: 60, today: today, now: t0)
            }
        }
    }

    @Test func progressCountsJiu() async throws {
        let (database, athlete, _, _) = try await setUp()
        let service = ProgressService(database)
        let xp = try await service.history(athleteId: athlete.id).history.totalXp
        let before = try await service.attributeLevels(athleteId: athlete.id)
        _ = try await JiuJitsuRepository(database).record(
            athleteId: athlete.id, on: today, minutes: 90, today: today, now: t0)
        #expect(try await service.history(athleteId: athlete.id).history.totalXp == xp + 450)
        let after = try await service.attributeLevels(athleteId: athlete.id)
        #expect(after[.perception]?.xp == (before[.perception]?.xp ?? 0) + 360)
        for attribute in [Attribute.strength, .agility, .vitality, .intelligence] {
            #expect(after[attribute]?.xp == (before[attribute]?.xp ?? 0) + 90)
        }
    }

    @Test func sameDaySums() async throws {
        let (database, athlete, _, _) = try await setUp()
        let repository = JiuJitsuRepository(database)
        for _ in 0..<2 {
            _ = try await repository.record(athleteId: athlete.id, on: today, minutes: 60, today: today, now: t0)
        }
        #expect(try await ProgressService(database).attributeLevels(athleteId: athlete.id)[.perception]?.xp == 480)
    }

    @Test func deleteRestores() async throws {
        let (database, athlete, _, _) = try await setUp()
        let service = ProgressService(database)
        let repository = JiuJitsuRepository(database)
        let xp = try await service.history(athleteId: athlete.id).history.totalXp
        let perception = try await service.attributeLevels(athleteId: athlete.id)[.perception]?.xp
        let training = try await repository.record(
            athleteId: athlete.id, on: today, minutes: 90, today: today, now: t0)
        try await repository.delete(training.id, now: t0)
        #expect(try await service.history(athleteId: athlete.id).history.totalXp == xp)
        #expect(try await service.attributeLevels(athleteId: athlete.id)[.perception]?.xp == perception)
        #expect(perception == 0)
        #expect(try await repository.trainings(athleteId: athlete.id).isEmpty)
    }

    @Test func perceptionAsOf() async throws {
        let (database, athlete, _, _) = try await setUp()
        _ = try await JiuJitsuRepository(database).record(
            athleteId: athlete.id, on: today, minutes: 90, today: today, now: t0)
        let service = ProgressService(database)
        #expect(try await service.attributeLevels(athleteId: athlete.id, asOf: startOfDay(today))[.perception]?.xp == 0)
        #expect(
            try await service.attributeLevels(athleteId: athlete.id, asOf: startOfDay(today.adding(days: 1)))[
                .perception]?.xp == 360)
    }

    @Test func completionKeepsJiuSilent() async throws {
        let (database, athlete, _, plans) = try await setUp()
        _ = try await JiuJitsuRepository(database).record(
            athleteId: athlete.id, on: today, minutes: 90, today: today, now: t0.addingTimeInterval(-60))
        let session = try await workout(database, plans[0], kg: 60, day: 0)
        let completion = try #require(try await ProgressService(database).completion(sessionId: session.id))
        #expect(completion.before.totalXp == 450)
        #expect(completion.after.totalXp - completion.before.totalXp == completion.progress.xp)
        #expect((completion.attributesBefore[.perception]?.xp ?? 0) == 360)
        #expect(completion.attributesAfter[.perception]?.xp == completion.attributesBefore[.perception]?.xp)
        #expect(completion.attributeGains == [.strength, .vitality])
    }

    /// A log made after the workout started, for that day or an earlier one, is cut like on the progress page (#247):
    /// by the start of its day, so it is in both pictures and "Treino concluído" does not lag behind.
    @Test func completionCountsJiuLoggedAfterTheWorkoutStarted() async throws {
        let (database, athlete, _, plans) = try await setUp()
        let session = try await workout(database, plans[0], kg: 60, day: 0)
        let later = t0.addingTimeInterval(6 * 3600)
        let repository = JiuJitsuRepository(database)
        _ = try await repository.record(athleteId: athlete.id, on: today, minutes: 90, today: today, now: later)
        _ = try await repository.record(
            athleteId: athlete.id, on: today.adding(days: -2), minutes: 30, today: today, now: later)
        let service = ProgressService(database)
        let completion = try #require(try await service.completion(sessionId: session.id))
        #expect(completion.before.totalXp == 600)
        #expect(completion.after.totalXp - completion.before.totalXp == completion.progress.xp)
        #expect(completion.attributesBefore[.perception]?.xp == 480)
        #expect(completion.attributeGains == [.strength, .vitality])
        // The same cut as the progress page right after the workout.
        let levels = try await service.attributeLevels(athleteId: athlete.id, asOf: later)
        #expect(completion.attributesAfter == levels)
    }

    /// A log of a later day is not part of this workout's picture.
    @Test func completionLeavesOutJiuOfALaterDay() async throws {
        let (database, athlete, _, plans) = try await setUp()
        let session = try await workout(database, plans[0], kg: 60, day: 0)
        let tomorrow = today.adding(days: 1)
        _ = try await JiuJitsuRepository(database).record(
            athleteId: athlete.id, on: tomorrow, minutes: 90, today: tomorrow, now: t0.addingTimeInterval(86_400))
        let completion = try #require(try await ProgressService(database).completion(sessionId: session.id))
        #expect(completion.before.totalXp == 0)
        #expect(completion.attributesAfter[.perception]?.xp == 0)
    }

    /// Past level 99 the level keeps counting and the rank stays S (docs/decisions/0045).
    @Test func completionPastLevelNinetyNineKeepsRankS() async throws {
        let (database, athlete, _, plans) = try await setUp()
        let repository = JiuJitsuRepository(database)
        let earlier = t0.addingTimeInterval(-3600)
        // 118 × 900 + 150 = 106350 XP, 34 short of the end of level 99 (106384), all logged before the workout.
        for _ in 0..<118 {
            _ = try await repository.record(athleteId: athlete.id, on: today, minutes: 180, today: today, now: earlier)
        }
        _ = try await repository.record(athleteId: athlete.id, on: today, minutes: 30, today: today, now: earlier)
        let session = try await workout(database, plans[0], kg: 60, day: 0)

        let completion = try #require(try await ProgressService(database).completion(sessionId: session.id))
        #expect(completion.before.totalXp == 106_350)
        #expect(completion.before.level == 99)
        #expect(completion.before.rank.id == .s)
        #expect(completion.after.level == 100)
        #expect(completion.after.rank.id == .s)
        #expect(completion.leveledUp)
        #expect(!completion.rankedUp)
    }

    /// Level 29 ends at 16866 XP: the workout that crosses it is the promotion to S.
    @Test func reachingLevelThirtyIsARankUpToS() async throws {
        let (database, athlete, _, plans) = try await setUp()
        let repository = JiuJitsuRepository(database)
        let earlier = t0.addingTimeInterval(-3600)
        // 18 × 900 + 4 × 150 = 16800 XP, 66 short of level 30.
        for _ in 0..<18 {
            _ = try await repository.record(athleteId: athlete.id, on: today, minutes: 180, today: today, now: earlier)
        }
        _ = try await repository.record(athleteId: athlete.id, on: today, minutes: 120, today: today, now: earlier)
        let session = try await workout(database, plans[0], kg: 60, day: 0)

        let completion = try #require(try await ProgressService(database).completion(sessionId: session.id))
        #expect(completion.before.totalXp == 16_800)
        #expect(completion.before.level == 29)
        #expect(completion.before.rank.id == .a)
        #expect(completion.after.level == 30)
        #expect(completion.after.rank.id == .s)
        #expect(completion.rankedUp)
    }
}
