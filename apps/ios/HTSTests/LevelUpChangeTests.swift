import Foundation
import HTSDomain
import HTSPersistence
import Testing

@testable import HTS

/// A level-up read from the progress around one write (ADR 0048): a jiu-jitsu log, a habit mark or a workout.
@Suite struct LevelUpChangeTests {
    let today = LocalDate("2026-11-30")!
    let monday = Date(timeIntervalSince1970: 1_794_142_800)  // 2026-11-03T12:00Z

    func setUp() async throws -> (AppDatabase, Athlete) {
        let database = try AppDatabase.inMemory()
        return (database, try await AthleteRepository(database).ensureLocalAthlete(displayName: "Leo"))
    }

    @Test func aLogThatRaisesTheLevelComesBack() async throws {
        let (database, athlete) = try await setUp()
        let service = ProgressService(database)
        let first = try await service.recordJiuJitsu(athleteId: athlete.id, on: today, minutes: 180, today: today)
        let levelUp = try #require(LevelUp(change: first.change))
        #expect(levelUp.levelBefore == 1)
        #expect(levelUp.level == 5)
        #expect(levelUp.newRank?.id == .d)
        #expect(levelUp.attributes.first { $0.attribute == .perception }?.xp == 720)

        // 1 h more (1200 XP) stays below level 6 (1207 XP).
        let second = try await service.recordJiuJitsu(athleteId: athlete.id, on: today, minutes: 60, today: today)
        #expect(second.change != nil)
        #expect(LevelUp(change: second.change) == nil)
    }

    @Test func withoutAChangeThereIsNoLevelUp() {
        #expect(LevelUp(change: nil) == nil)
    }

    /// What the habit page does: marking yesterday can close a cycle that today's mark was waiting for.
    @Test func markingYesterdayOnTheHabitPage() async throws {
        let (database, athlete) = try await setUp()
        let run = ImportedActivity(
            id: UUID(), athleteId: athlete.id, source: "garmin", externalId: "run", activityType: "RUNNING",
            startedAt: monday, durationSeconds: 20 * 60, createdAt: monday)
        try await database.writer.write { try run.insert($0) }
        let repository = HabitRepository(database)
        let habit = try await repository.create(athleteId: athlete.id, name: "Creatina")
        // Days -7 to -2 and today are marked; yesterday is the hole in a run of eight.
        for back in [7, 6, 5, 4, 3, 2, 0] {
            let day = today.adding(days: -back)
            try await repository.setDone(habitId: habit.id, on: day, done: true, today: day)
        }
        let change = try await ProgressService(database).markHabit(
            athleteId: athlete.id, habitId: habit.id, on: today.adding(days: -1), done: true, today: today)
        let levelUp = try #require(LevelUp(change: change))
        #expect(levelUp.level == 2)
        #expect(levelUp.attributes.map(\.attribute) == [.vitality])
    }

    /// A template with one set of Supino: 50 XP a workout.
    private func template(_ database: AppDatabase, _ athlete: Athlete) async throws -> TemplatePlan {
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
        return try #require(try await PlanRepository(database).plan(arcId: arc.id)?.templates.first)
    }

    private func workout(
        _ database: AppDatabase, _ template: TemplatePlan, day: Int
    ) async throws -> ProgressService.Completion {
        let sessions = SessionRepository(database)
        let start = monday.addingTimeInterval(Double(day) * 86_400)
        let session = try await sessions.start(template, now: start, timeZone: TimeZone(identifier: "UTC")!)
        for var set in try await sessions.sets(sessionId: session.id) {
            set.completed = true
            try await sessions.save(set)
        }
        _ = try await sessions.finish(sessionId: session.id, now: start.addingTimeInterval(3600))
        return try #require(try await ProgressService(database).completion(sessionId: session.id))
    }

    /// 50 XP each: the first two stay in level 1 (108 XP), the third reaches level 2.
    @Test func aWorkoutLevelsUpOnlyWhenItCrossesALevel() async throws {
        let (database, athlete) = try await setUp()
        let template = try await template(database, athlete)
        #expect(LevelUp(completion: try await workout(database, template, day: 0)) == nil)
        #expect(LevelUp(completion: try await workout(database, template, day: 1)) == nil)
        let third = try #require(LevelUp(completion: try await workout(database, template, day: 2)))
        #expect(third.level == 2)
        #expect(third.newRank == nil)
        #expect(third.attributes.map(\.attribute) == [.strength, .vitality])
    }

    /// 2 h 30 of jiu-jitsu two days before (750 XP) and two workouts (850 XP) sit in level 4; the third workout
    /// (900 XP) passes 864 XP: level 5 and rank D.
    @Test func aWorkoutThatReachesANewRankSaysSo() async throws {
        let (database, athlete) = try await setUp()
        let template = try await template(database, athlete)
        let jiuDay = LocalDate("2026-11-01")!
        _ = try await JiuJitsuRepository(database).record(
            athleteId: athlete.id, on: jiuDay, minutes: 150, today: jiuDay)
        #expect(LevelUp(completion: try await workout(database, template, day: 0)) == nil)
        #expect(LevelUp(completion: try await workout(database, template, day: 1)) == nil)
        let completion = try await workout(database, template, day: 2)
        #expect(completion.rankedUp)
        let levelUp = try #require(LevelUp(completion: completion))
        #expect(levelUp.levelBefore == 4)
        #expect(levelUp.level == 5)
        #expect(levelUp.newRank?.id == .d)
    }
}
