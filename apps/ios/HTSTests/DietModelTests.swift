import Foundation
import HTSDomain
import HTSPersistence
import Testing

@testable import HTS

@MainActor
@Suite struct DietModelTests {
    let today = LocalDate.today

    /// Four meals created long ago; lunch and dinner take a free meal.
    func setUp() async throws -> (DietModel, AppDatabase, Athlete) {
        let database = try AppDatabase.inMemory()
        let athlete = try await AthleteRepository(database).ensureLocalAthlete(displayName: "Leo")
        let created = Date.now.addingTimeInterval(-30 * 86_400)
        try await database.writer.write { db in
            for (index, name) in ["Café da manhã", "Almoço", "Lanche da tarde", "Janta"].enumerated() {
                try Meal(
                    id: UUIDv7.make(at: created), athleteId: athlete.id, name: name, position: index,
                    allowsFree: index % 2 == 1, createdAt: created
                ).insert(db)
            }
        }
        return (DietModel(database: database, athleteId: athlete.id), database, athlete)
    }

    @Test func aTapMarksAndAnotherUnmarks() async throws {
        let (model, _, _) = try await setUp()
        await model.load(day: today)
        let breakfast = try #require(model.day?.meals.first)
        #expect(await model.toggle(breakfast, today: today))
        #expect(model.day?.meals.first?.state == .done)
        #expect(model.day?.done == 1)
        #expect(model.dayXP == 0)

        let done = try #require(model.day?.meals.first)
        #expect(await model.toggle(done, today: today))
        #expect(model.day?.meals.first?.state == .pending)
    }

    @Test func theDayShowsItsXPAndTheStatsFollow() async throws {
        let (model, _, _) = try await setUp()
        await model.load(day: today)
        for meal in try #require(model.day?.meals).dropLast() { await model.toggle(meal, today: today) }
        #expect(model.dayXP == 40)
        #expect(model.stats?.almostDays == 1)

        let dinner = try #require(model.day?.meals.last)
        #expect(await model.markFree(dinner, today: today))
        #expect(model.day?.meals.last?.state == .free)
        #expect(model.day?.freeMealsLeft == 1)
        #expect(model.dayXP == 100)
        #expect(model.stats?.fullDays == 1)
        #expect(model.stats?.freeMeals == 1)
        #expect(model.markError == false)
    }

    @Test func aFreeBreakfastIsRefusedAndShowsTheError() async throws {
        let (model, _, _) = try await setUp()
        await model.load(day: today)
        let breakfast = try #require(model.day?.meals.first)
        #expect(await model.markFree(breakfast, today: today) == false)
        #expect(model.markError)
        #expect(model.day?.done == 0)
    }

    @Test func yesterdayIsMarkedOnItsOwnDay() async throws {
        let (model, database, athlete) = try await setUp()
        let yesterday = today.adding(days: -1)
        await model.load(day: yesterday)
        let breakfast = try #require(model.day?.meals.first)
        #expect(await model.toggle(breakfast, today: today))
        let repository = MealRepository(database)
        #expect(try await repository.day(athleteId: athlete.id, yesterday).done == 1)
        #expect(try await repository.day(athleteId: athlete.id, today).done == 0)
    }
}
