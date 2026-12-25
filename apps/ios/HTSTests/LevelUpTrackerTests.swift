import Foundation
import HTSDomain
import HTSPersistence
import Testing

@testable import HTS

/// The progress is read before and after a write; a rise of the level comes back as a `LevelUp` (ADR 0048).
@Suite struct LevelUpTrackerTests {
    let today = LocalDate("2026-11-30")!

    func setUp() async throws -> (AppDatabase, Athlete) {
        let database = try AppDatabase.inMemory()
        return (database, try await AthleteRepository(database).ensureLocalAthlete(displayName: "Leo"))
    }

    @Test func aWriteThatRaisesTheLevelComesBack() async throws {
        let (database, athlete) = try await setUp()
        let levelUp = try await LevelUpTracker(database: database, athleteId: athlete.id).around {
            _ = try await JiuJitsuRepository(database).record(
                athleteId: athlete.id, on: today, minutes: 180, today: today)
        }
        #expect(levelUp?.levelBefore == 1)
        #expect(levelUp?.level == 5)
        #expect(levelUp?.newRank?.id == .d)
        #expect(levelUp?.attributes.first { $0.attribute == .perception }?.xp == 720)
    }

    @Test func aWriteThatChangesNothingGivesNil() async throws {
        let (database, athlete) = try await setUp()
        let levelUp = await LevelUpTracker(database: database, athleteId: athlete.id).around {}
        #expect(levelUp == nil)
    }

    @Test func theErrorOfTheWritePropagates() async throws {
        let (database, athlete) = try await setUp()
        await #expect(throws: JiuJitsuError.invalidDuration) {
            try await LevelUpTracker(database: database, athleteId: athlete.id).around {
                _ = try await JiuJitsuRepository(database).record(
                    athleteId: athlete.id, on: today, minutes: 45, today: today)
            }
        }
    }

    /// The write is what matters: when the progress cannot be read, it still counts as saved and the window is
    /// only skipped.
    @Test func aFailedReadSkipsTheWindowAndKeepsTheWrite() async {
        struct ReadFailed: Error {}
        var wrote = false
        let levelUp = await LevelUpTracker { throw ReadFailed() }.around { wrote = true }
        #expect(wrote)
        #expect(levelUp == nil)
    }

    /// What the habit page does: marking yesterday can close a cycle that today's mark was waiting for.
    @Test func markingYesterdayOnTheHabitPage() async throws {
        let (database, athlete) = try await setUp()
        let start = Date(timeIntervalSince1970: 1_794_142_800)
        let run = ImportedActivity(
            id: UUID(), athleteId: athlete.id, source: "garmin", externalId: "run", activityType: "RUNNING",
            startedAt: start, durationSeconds: 20 * 60, createdAt: start)
        try await database.writer.write { try run.insert($0) }
        let repository = HabitRepository(database)
        let habit = try await repository.create(athleteId: athlete.id, name: "Creatina")
        // Days -7 to -2 and today are marked; yesterday is the hole in a run of eight.
        for back in [7, 6, 5, 4, 3, 2, 0] {
            let day = today.adding(days: -back)
            try await repository.setDone(habitId: habit.id, on: day, done: true, today: day)
        }
        let levelUp = try await LevelUpTracker(database: database, athleteId: athlete.id).around {
            try await repository.setDone(habitId: habit.id, on: today.adding(days: -1), done: true, today: today)
        }
        #expect(levelUp?.level == 2)
        #expect(levelUp?.attributes.map(\.attribute) == [.vitality])
    }

    /// A finished workout: the completion already has both pictures.
    @Test func aCompletionWithoutALevelUpIsNil() async throws {
        let (database, athlete) = try await setUp()
        let season = try await SeasonService(database).season(named: "Jiu-Jitsu", athleteId: athlete.id)
        let arc = try await ArcService(database).save(
            ArcDraft(
                name: "Recrutamento", kanji: "試", weeks: 2, startDate: LocalDate("2026-11-02")!,
                templates: [.init(origin: .new, name: "Linha de Frente")]),
            athleteId: athlete.id, seasonId: season.id)
        let plan = try #require(try await PlanRepository(database).plan(arcId: arc.id))
        var draft = try #require(try await TemplateService(database).draft(templateId: plan.templates[0].template.id))
        draft.blocks = [.init(exercises: [.init(name: "Supino", setsText: "1", targetText: "8")])]
        try await TemplateService(database).save(draft)
        let filled = try #require(try await PlanRepository(database).plan(arcId: arc.id)?.templates.first)
        let sessions = SessionRepository(database)
        let monday = Date(timeIntervalSince1970: 1_794_142_800)

        func workout(at start: Date) async throws -> ProgressService.Completion {
            let session = try await sessions.start(filled, now: start, timeZone: TimeZone(identifier: "UTC")!)
            for var set in try await sessions.sets(sessionId: session.id) {
                set.completed = true
                try await sessions.save(set)
            }
            _ = try await sessions.finish(sessionId: session.id, now: start.addingTimeInterval(3600))
            return try #require(try await ProgressService(database).completion(sessionId: session.id))
        }

        // 50 XP each: the first two stay in level 1 (108 XP), the third reaches level 2.
        #expect(LevelUp(completion: try await workout(at: monday)) == nil)
        #expect(LevelUp(completion: try await workout(at: monday.addingTimeInterval(86_400))) == nil)
        let third = try #require(LevelUp(completion: try await workout(at: monday.addingTimeInterval(2 * 86_400))))
        #expect(third.level == 2)
        #expect(third.attributes.map(\.attribute) == [.strength, .vitality])
    }
}
