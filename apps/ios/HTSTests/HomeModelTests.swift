import Foundation
import HTSDomain
import HTSPersistence
import Testing

@testable import HTS

@MainActor
@Suite struct HomeModelTests {
    @Test func showsLevelNextWorkoutAndWeek() async throws {
        let database = try AppDatabase.inMemory()
        let athlete = try await AthleteRepository(database).ensureLocalAthlete(displayName: "Leo")
        let service = ArcService(database)
        let season = try await SeasonService(database).season(named: "Jiu-Jitsu", athleteId: athlete.id)
        let arc = try await service.save(
            ArcDraft(
                name: "Recrutamento", kanji: "試", weeks: 2, startDate: LocalDate("2026-11-02")!,
                templates: [.init(origin: .new, name: "Linha de Frente"), .init(origin: .new, name: "Trincheira")]),
            athleteId: athlete.id, seasonId: season.id)
        let plan = try #require(try await PlanRepository(database).plan(arcId: arc.id))
        var draft = try #require(try await TemplateService(database).draft(templateId: plan.templates[0].template.id))
        draft.blocks = [.init(exercises: [.init(name: "Supino", setsText: "1", targetText: "8")])]
        try await TemplateService(database).save(draft)
        let filled = try #require(try await PlanRepository(database).plan(arcId: arc.id)?.templates.first)

        let model = HomeModel(database: database, athleteId: athlete.id)
        await model.load(today: LocalDate("2026-11-04")!)
        #expect(model.history?.totalXp == 0)
        #expect(model.next?.plan.template.letter == "A")
        #expect(model.weekGoal == 2)

        let sessions = SessionRepository(database)
        let monday = Date(timeIntervalSince1970: 1_794_142_800)  // 2026-11-03T12:00Z
        let session = try await sessions.start(filled, now: monday, timeZone: TimeZone(identifier: "UTC")!)
        for var set in try await sessions.sets(sessionId: session.id) {
            set.completed = true
            try await sessions.save(set)
        }
        _ = try await sessions.finish(sessionId: session.id, now: monday.addingTimeInterval(3600))

        await model.load(today: LocalDate("2026-11-04")!)
        #expect(model.history?.totalXp == 50)
        #expect(model.next?.plan.template.letter == "B")
        #expect(model.next?.completed == 1)
        #expect(model.weekDone == 1)
    }

    /// A paused arc (#222): the Home shows it paused, with no next workout, until it is resumed.
    @Test func aPausedArcHasNoNextWorkout() async throws {
        let database = try AppDatabase.inMemory()
        let athlete = try await AthleteRepository(database).ensureLocalAthlete(displayName: "Leo")
        let season = try await SeasonService(database).season(named: "Jiu-Jitsu", athleteId: athlete.id)
        let arc = try await ArcService(database).save(
            ArcDraft(
                name: "Base Volume 2", kanji: "基", weeks: 2, startDate: LocalDate("2026-11-16")!,
                templates: [.init(origin: .new, name: "Força")]),
            athleteId: athlete.id, seasonId: season.id)
        try await ArcService(database).pause(arcId: arc.id)

        let model = HomeModel(database: database, athleteId: athlete.id)
        await model.load(today: LocalDate("2026-11-16")!)
        #expect(model.pausedArc?.id == arc.id)
        #expect(model.next == nil)

        try await ArcService(database).resume(arcId: arc.id)
        await model.load(today: LocalDate("2026-11-16")!)
        #expect(model.pausedArc == nil)
        #expect(model.next?.plan.template.letter == "A")
    }

    @Test func fillerArcsAreNeverTheNextWorkout() async throws {
        let database = try AppDatabase.inMemory()
        let athlete = try await AthleteRepository(database).ensureLocalAthlete(displayName: "Leo")
        let service = ArcService(database)
        let season = try await SeasonService(database).season(named: "Jiu-Jitsu", athleteId: athlete.id)
        try await service.save(
            ArcDraft(
                name: "Manutenção", kanji: "守", kind: .filler, startDate: LocalDate("2026-11-02")!,
                templates: [.init(origin: .new, name: "PP"), .init(origin: .new, name: "FB")]),
            athleteId: athlete.id, seasonId: season.id)
        let model = HomeModel(database: database, athleteId: athlete.id)
        await model.load(today: LocalDate("2026-11-04")!)
        #expect(model.next == nil)

        try await service.save(
            ArcDraft(
                name: "Recrutamento", kanji: "試", weeks: 2, startDate: LocalDate("2026-11-02")!,
                templates: [.init(origin: .new, name: "Linha de Frente")]),
            athleteId: athlete.id, seasonId: season.id)
        await model.load(today: LocalDate("2026-11-04")!)
        #expect(model.next?.arc.name == "Recrutamento")
    }

    @Test func withoutHabitsThereAreNone() async throws {
        let database = try AppDatabase.inMemory()
        let athlete = try await AthleteRepository(database).ensureLocalAthlete(displayName: "Leo")
        let model = HomeModel(database: database, athleteId: athlete.id)
        await model.load(today: LocalDate("2026-11-04")!)
        #expect(model.habits.isEmpty)
    }

    @Test func togglingAHabitMarksTodayAndReloads() async throws {
        let database = try AppDatabase.inMemory()
        let athlete = try await AthleteRepository(database).ensureLocalAthlete(displayName: "Leo")
        let habit = try await HabitRepository(database).create(athleteId: athlete.id, name: "Beber água")
        let model = HomeModel(database: database, athleteId: athlete.id)
        let today = LocalDate("2026-11-04")!
        await model.load(today: today)
        #expect(model.habits.map(\.doneToday) == [false])

        await model.toggle(habit.id, today: today)
        #expect(model.habits.map(\.doneToday) == [true])
        #expect(model.habits.first?.streak.current == 1)

        await model.toggle(habit.id, today: today)
        #expect(model.habits.map(\.doneToday) == [false])
    }

    @Test func theNextDayStartsUndone() async throws {
        let database = try AppDatabase.inMemory()
        let athlete = try await AthleteRepository(database).ensureLocalAthlete(displayName: "Leo")
        let habit = try await HabitRepository(database).create(athleteId: athlete.id, name: "Creatina")
        let model = HomeModel(database: database, athleteId: athlete.id)
        let today = LocalDate("2026-11-04")!
        await model.toggle(habit.id, today: today)
        #expect(model.habits.first?.doneToday == true)
        await model.load(today: today.adding(days: 1))
        #expect(model.habits.first?.doneToday == false)
    }

    @Test func aDeletedHabitIsNotShown() async throws {
        let database = try AppDatabase.inMemory()
        let athlete = try await AthleteRepository(database).ensureLocalAthlete(displayName: "Leo")
        let repository = HabitRepository(database)
        let habit = try await repository.create(athleteId: athlete.id, name: "Dormir 8 h")
        let model = HomeModel(database: database, athleteId: athlete.id)
        await model.load(today: LocalDate("2026-11-04")!)
        #expect(model.habits.count == 1)
        try await repository.delete(habit.id)
        await model.load(today: LocalDate("2026-11-04")!)
        #expect(model.habits.isEmpty)
    }

    /// Jiu-jitsu (ADR 0040): 30 min from zero (150 XP) closes level 1 (108 XP); the rank stays Recruta.
    @Test func recordingJiuJitsuThatCrossesALevelReturnsIt() async throws {
        let database = try AppDatabase.inMemory()
        let athlete = try await AthleteRepository(database).ensureLocalAthlete(displayName: "Leo")
        let model = HomeModel(database: database, athleteId: athlete.id)
        let today = LocalDate("2026-11-30")!
        await model.load(today: today)

        let levelUp = await model.recordJiuJitsu(minutes: 30, on: today, today: today)
        #expect(levelUp == JiuJitsuLevelUp(level: 2, rank: nil))
        #expect(model.jiuJitsuError == false)
        #expect(model.history?.totalXp == 150)
        #expect(try await JiuJitsuRepository(database).trainings(athleteId: athlete.id).count == 1)
    }

    /// 3 h from zero (900 XP) reaches level 5 and the rank Soldado; 1 h more (1200 XP) stays below level 6 (1207 XP).
    @Test func recordingJiuJitsuWithoutALevelReturnsNil() async throws {
        let database = try AppDatabase.inMemory()
        let athlete = try await AthleteRepository(database).ensureLocalAthlete(displayName: "Leo")
        let model = HomeModel(database: database, athleteId: athlete.id)
        let today = LocalDate("2026-11-30")!

        let first = await model.recordJiuJitsu(minutes: 180, on: today.adding(days: -1), today: today)
        #expect(first?.level == 5)
        #expect(first?.rank?.name == "Soldado")

        let second = await model.recordJiuJitsu(minutes: 60, on: today, today: today)
        #expect(second == nil)
        #expect(model.jiuJitsuError == false)
        #expect(model.history?.totalXp == 1200)
    }

    /// A log that crosses a lap (ADR 0041) is a prestige: 118 × 3 h (106200 XP) plus a 20-min run (100 XP) sit at
    /// level 99; 30 min more (106450 XP) pass the lap by 66 XP, back to level 1 and Recruta with one star.
    @Test func recordingJiuJitsuThatCrossesALapReturnsThePrestige() async throws {
        let database = try AppDatabase.inMemory()
        let athlete = try await AthleteRepository(database).ensureLocalAthlete(displayName: "Leo")
        let model = HomeModel(database: database, athleteId: athlete.id)
        let today = LocalDate("2026-11-30")!
        let repository = JiuJitsuRepository(database)
        for _ in 0..<118 {
            _ = try await repository.record(athleteId: athlete.id, on: today, minutes: 180, today: today)
        }
        let start = Date(timeIntervalSince1970: 1_794_142_800)
        let run = ImportedActivity(
            id: UUID(), athleteId: athlete.id, source: "garmin", externalId: "run", activityType: "RUNNING",
            startedAt: start, durationSeconds: 20 * 60, createdAt: start)
        try await database.writer.write { try run.insert($0) }
        await model.load(today: today)
        #expect(model.history?.level == 99)
        #expect(model.history?.prestige == 0)

        let levelUp = await model.recordJiuJitsu(minutes: 30, on: today, today: today)
        #expect(levelUp?.prestige == 1)
        #expect(levelUp?.level == 1)
        #expect(levelUp?.rank?.id == .e)
        #expect(model.history?.totalXp == Progression().cycleXp + 66)
    }

    @Test func aRejectedJiuJitsuLogSetsTheError() async throws {
        let database = try AppDatabase.inMemory()
        let athlete = try await AthleteRepository(database).ensureLocalAthlete(displayName: "Leo")
        let model = HomeModel(database: database, athleteId: athlete.id)
        let today = LocalDate("2026-11-30")!

        let levelUp = await model.recordJiuJitsu(minutes: 30, on: today.adding(days: -8), today: today)
        #expect(levelUp == nil)
        #expect(model.jiuJitsuError == true)
        #expect(try await JiuJitsuRepository(database).trainings(athleteId: athlete.id).isEmpty)
    }
}
