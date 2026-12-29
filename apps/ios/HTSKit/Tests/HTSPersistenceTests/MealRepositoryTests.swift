import Foundation
import GRDB
import HTSDomain
import Testing

@testable import HTSPersistence

@Suite struct MealRepositoryTests {
    /// A Wednesday; its week runs from 2026-12-07 to 2026-12-13.
    let today = LocalDate("2026-12-09")!
    let now = Date(timeIntervalSince1970: 1_800_000_000)
    /// Long before any day of the tests, so every meal is planned on all of them.
    let longAgo = Date(timeIntervalSince1970: 1_700_000_000)

    /// The four meals of the diet; lunch and dinner take a free meal.
    func setUp() async throws -> (AppDatabase, Athlete, MealRepository, [Meal]) {
        let database = try AppDatabase.inMemory()
        let athlete = try await AthleteRepository(database).ensureLocalAthlete(displayName: "Leo")
        let meals = ["Café da manhã", "Almoço", "Lanche da tarde", "Janta"].enumerated().map { index, name in
            Meal(
                id: UUIDv7.make(at: longAgo), athleteId: athlete.id, name: name, position: index,
                allowsFree: index % 2 == 1, items: [MealItem(name: "Ovos", amount: "4 un.")], kcal: 650, proteinG: 38,
                carbG: 72, fatG: 23, createdAt: longAgo)
        }
        try await database.writer.write { db in for meal in meals { try meal.insert(db) } }
        return (database, athlete, MealRepository(database), meals)
    }

    func rows(_ database: AppDatabase) async throws -> [MealCheck] {
        try await database.writer.read { db in try MealCheck.order(Column("created_at"), Column("id")).fetchAll(db) }
    }

    @Test func theDayListsTheMealsInOrderWithTheirItems() async throws {
        let (_, athlete, repo, meals) = try await setUp()
        let day = try await repo.day(athleteId: athlete.id, today)
        #expect(day.meals.map(\.meal.name) == ["Café da manhã", "Almoço", "Lanche da tarde", "Janta"])
        #expect(day.meals.map(\.state) == [.pending, .pending, .pending, .pending])
        #expect(day.meals.first?.meal.items == meals[0].items)
        #expect(day.done == 0)
        #expect(day.total == 4)
        #expect(day.freeMealsLeft == 2)
        #expect(day.freeMealsPerWeek == 2)
    }

    @Test func marksAndUnmarksReusingTheRow() async throws {
        let (database, athlete, repo, meals) = try await setUp()
        try await repo.mark(mealId: meals[0].id, on: today, as: .done, today: today, now: now)
        try await repo.mark(mealId: meals[0].id, on: today, as: .done, today: today, now: now)
        #expect(try await repo.day(athleteId: athlete.id, today).meals.map(\.state).first == .done)
        #expect(try await rows(database).count == 1)

        try await repo.mark(mealId: meals[0].id, on: today, as: .pending, today: today, now: now)
        #expect(try await repo.day(athleteId: athlete.id, today).done == 0)
        try await repo.mark(mealId: meals[0].id, on: today, as: .done, today: today, now: now)
        let all = try await rows(database)
        #expect(all.count == 1)
        #expect(all.first?.deletedAt == nil)
    }

    @Test func onlyTodayAndYesterdayCanBeMarked() async throws {
        let (_, athlete, repo, meals) = try await setUp()
        try await repo.mark(mealId: meals[0].id, on: today.adding(days: -1), as: .done, today: today, now: now)
        #expect(try await repo.day(athleteId: athlete.id, today.adding(days: -1)).done == 1)
        await #expect(throws: MealError.notMarkable) {
            try await repo.mark(mealId: meals[0].id, on: today.adding(days: -2), as: .done, today: today, now: now)
        }
        await #expect(throws: MealError.notMarkable) {
            try await repo.mark(mealId: meals[0].id, on: today.adding(days: 1), as: .done, today: today, now: now)
        }
        await #expect(throws: MealError.notMarkable) {
            try await repo.mark(mealId: UUIDv7.make(), on: today, as: .done, today: today, now: now)
        }
    }

    @Test func aFreeMealCountsAsDoneAndTakesOneOfTheWeek() async throws {
        let (database, athlete, repo, meals) = try await setUp()
        try await repo.mark(mealId: meals[1].id, on: today, as: .free, today: today, now: now)
        var day = try await repo.day(athleteId: athlete.id, today)
        #expect(day.meals[1].state == .free)
        #expect(day.done == 1)
        #expect(day.freeMealsLeft == 1)

        // Free to planned and back keeps one row and gives the free meal back.
        try await repo.mark(mealId: meals[1].id, on: today, as: .done, today: today, now: now)
        day = try await repo.day(athleteId: athlete.id, today)
        #expect(day.meals[1].state == .done)
        #expect(day.freeMealsLeft == 2)
        try await repo.mark(mealId: meals[1].id, on: today, as: .free, today: today, now: now)
        #expect(try await rows(database).count == 1)
    }

    @Test func onlyLunchAndDinnerCanBeFree() async throws {
        let (_, _, repo, meals) = try await setUp()
        await #expect(throws: MealError.freeNotAllowed) {
            try await repo.mark(mealId: meals[0].id, on: today, as: .free, today: today, now: now)
        }
    }

    @Test func theThirdFreeMealOfTheWeekIsRefused() async throws {
        let (_, athlete, repo, meals) = try await setUp()
        let yesterday = today.adding(days: -1)
        try await repo.mark(mealId: meals[1].id, on: yesterday, as: .free, today: today, now: now)
        try await repo.mark(mealId: meals[3].id, on: yesterday, as: .free, today: today, now: now)
        #expect(try await repo.day(athleteId: athlete.id, today).freeMealsLeft == 0)
        await #expect(throws: MealError.noFreeMealsLeft) {
            try await repo.mark(mealId: meals[1].id, on: today, as: .free, today: today, now: now)
        }
        // Marking again one that is already free is not a third.
        try await repo.mark(mealId: meals[1].id, on: yesterday, as: .free, today: today, now: now)
        // Planned still works.
        try await repo.mark(mealId: meals[1].id, on: today, as: .done, today: today, now: now)
    }

    @Test func theFreeMealsComeBackOnMonday() async throws {
        let (_, athlete, repo, meals) = try await setUp()
        let sunday = LocalDate("2026-12-13")!
        try await repo.mark(mealId: meals[1].id, on: sunday, as: .free, today: sunday, now: now)
        try await repo.mark(mealId: meals[3].id, on: sunday, as: .free, today: sunday, now: now)
        let monday = sunday.adding(days: 1)
        #expect(try await repo.day(athleteId: athlete.id, monday).freeMealsLeft == 2)
        try await repo.mark(mealId: meals[1].id, on: monday, as: .free, today: monday, now: now)
        // Each week keeps its own count: Sunday is still out of free meals, Monday has one left.
        #expect(try await repo.day(athleteId: athlete.id, sunday).freeMealsLeft == 0)
        #expect(try await repo.day(athleteId: athlete.id, monday).freeMealsLeft == 1)
    }

    @Test func twoLiveRowsOfTheSameMealCountOnce() async throws {
        let (database, athlete, repo, meals) = try await setUp()
        try await database.writer.write { db in
            for _ in 0..<2 {
                try MealCheck(
                    id: UUIDv7.make(at: now), athleteId: athlete.id, mealId: meals[1].id, localDate: today, free: true,
                    createdAt: now
                ).insert(db)
            }
        }
        let day = try await repo.day(athleteId: athlete.id, today)
        #expect(day.done == 1)
        #expect(day.freeMealsLeft == 1)
        let days = try await database.writer.read { db in try MealRepository.dietDays(athleteId: athlete.id, db) }
        #expect(days == [DietDay(localDate: today, done: 1, total: 4)])

        try await repo.mark(mealId: meals[1].id, on: today, as: .pending, today: today, now: now)
        #expect(try await rows(database).allSatisfy { $0.deletedAt != nil })
    }

    @Test func aMealAddedLaterDoesNotMakeOldDaysIncomplete() async throws {
        let (database, athlete, repo, meals) = try await setUp()
        for meal in meals { try await repo.mark(mealId: meal.id, on: today, as: .done, today: today, now: now) }
        let added = Calendar.current.date(byAdding: .day, value: 5, to: today.startOfDay())!
        let later = today.adding(days: 5)
        try await database.writer.write { db in
            try Meal(id: UUIDv7.make(at: added), athleteId: athlete.id, name: "Ceia", position: 4, createdAt: added)
                .insert(db)
            // And lunch leaves the diet on that day.
            var lunch = meals[1]
            lunch.deletedAt = added
            lunch.updatedAt = added
            try lunch.update(db)
        }
        try await repo.mark(mealId: meals[0].id, on: later, as: .done, today: later, now: added)
        let days = try await database.writer.read { db in try MealRepository.dietDays(athleteId: athlete.id, db) }
        #expect(
            days == [
                DietDay(localDate: today, done: 4, total: 4),
                // Breakfast, snack, dinner and the new one; lunch is gone.
                DietDay(localDate: later, done: 1, total: 4),
            ])
    }

    @Test func statsCountDaysMealsAndFreeMeals() async throws {
        let (_, athlete, repo, meals) = try await setUp()
        let yesterday = today.adding(days: -1)
        for meal in meals { try await repo.mark(mealId: meal.id, on: yesterday, as: .done, today: today, now: now) }
        for meal in meals.dropLast() {
            try await repo.mark(
                mealId: meal.id, on: today, as: meal.allowsFree ? .free : .done, today: today, now: now)
        }
        let stats = try await repo.stats(athleteId: athlete.id)
        #expect(stats.fullDays == 1)
        #expect(stats.almostDays == 1)
        #expect(stats.perfectWeeks == 0)
        #expect(stats.freeMeals == 1)
        #expect(stats.meals.map(\.meal.name) == ["Café da manhã", "Almoço", "Lanche da tarde", "Janta"])
        #expect(stats.meals.map(\.days) == [2, 2, 2, 1])
    }
}

/// Diet XP in the progress and the VIT it gives (docs/decisions/0049).
@Suite struct ProgressServiceDietTests {
    let today = LocalDate("2026-12-09")!
    let now = Date(timeIntervalSince1970: 1_800_000_000)

    @Test func aFullDayAndAnAlmostDayAddToTheTotalAndToVitality() async throws {
        let (database, athlete, repo, meals) = try await MealRepositoryTests().setUp()
        let service = ProgressService(database)
        var change: ProgressService.Change?
        for meal in meals {
            change = try await service.markMeal(
                athleteId: athlete.id, mealId: meal.id, on: today, as: .done, today: today, now: now)
        }
        // The last meal took the day from 40 to 100.
        #expect(change?.before.history.totalXp == 40)
        #expect(change?.after.history.totalXp == 100)
        #expect(change?.after.attributes[.vitality]?.xp == 100)

        for meal in meals.dropLast() {
            try await repo.mark(mealId: meal.id, on: today.adding(days: -1), as: .done, today: today, now: now)
        }
        #expect(try await service.history(athleteId: athlete.id).history.totalXp == 140)
        let levels = try await service.attributeLevels(athleteId: athlete.id)
        #expect(levels[.vitality]?.xp == 140)
        #expect(levels[.strength]?.xp == 0)

        // Before today started, only yesterday counts.
        let asOf = try await service.attributeLevels(athleteId: athlete.id, asOf: today.startOfDay())
        #expect(asOf[.vitality]?.xp == 40)
    }

    @Test func unmarkingTakesTheXPBack() async throws {
        let (database, athlete, repo, meals) = try await MealRepositoryTests().setUp()
        for meal in meals { try await repo.mark(mealId: meal.id, on: today, as: .done, today: today, now: now) }
        let change = try await ProgressService(database).markMeal(
            athleteId: athlete.id, mealId: meals[0].id, on: today, as: .pending, today: today, now: now)
        #expect(change?.before.history.totalXp == 100)
        #expect(change?.after.history.totalXp == 40)
    }
}
