import Foundation
import GRDB
import HTSDomain

public enum MealError: Error, Equatable {
    /// The day is not today or yesterday, or the meal is gone.
    case notMarkable
    /// Only lunch and dinner can be a free meal.
    case freeNotAllowed
    /// The week's free meals are used up.
    case noFreeMealsLeft
}

/// What the athlete did with a meal on a day.
public enum MealState: Hashable, Sendable {
    case pending
    /// Eaten as planned.
    case done
    /// A free meal in its place; counts as done.
    case free
}

/// A meal of the diet with its state on a day.
public struct MealSummary: Hashable, Sendable, Identifiable {
    public let meal: Meal
    public let state: MealState
    public var id: UUID { meal.id }
}

/// The diet on one day, as the Alimentação tab shows it.
public struct DietDaySummary: Hashable, Sendable {
    public let day: LocalDate
    public let meals: [MealSummary]
    /// Free meals still available in the week of `day`.
    public let freeMealsLeft: Int
    public let freeMealsPerWeek: Int

    public var done: Int { meals.filter { $0.state != .pending }.count }
    public var total: Int { meals.count }
}

/// The athlete's history with the diet.
public struct DietStats: Hashable, Sendable {
    public struct MealCount: Hashable, Sendable, Identifiable {
        public let meal: Meal
        /// Days the meal was done, free or not.
        public let days: Int
        public var id: UUID { meal.id }
    }

    /// Days with every meal done.
    public let fullDays: Int
    /// Days with exactly one meal missing.
    public let almostDays: Int
    /// Weeks with their 7 days full.
    public let perfectWeeks: Int
    /// Free meals eaten, ever.
    public let freeMeals: Int
    /// Live meals in the order of the day.
    public let meals: [MealCount]
}

/// The diet's meals and their daily checks (docs/decisions/0049). The meals come from the server's seed; the app
/// only marks them.
public struct MealRepository: Sendable {
    private let database: AppDatabase

    public init(_ database: AppDatabase) {
        self.database = database
    }

    /// The live meals in the order of the day, with what was done on `day`.
    public func day(athleteId: UUID, _ day: LocalDate) async throws -> DietDaySummary {
        let progression = Progression()
        return try await database.writer.read { db in
            let states = try Self.states(athleteId: athleteId, on: day, db)
            let meals = try Self.liveMeals(athleteId: athleteId, db)
                .map { MealSummary(meal: $0, state: states[$0.id] ?? .pending) }
            return DietDaySummary(
                day: day, meals: meals,
                freeMealsLeft: progression.dietFreeMealsLeft(try Self.freeDates(athleteId: athleteId, db), on: day),
                freeMealsPerWeek: progression.rules.diet.freeMealsPerWeek)
        }
    }

    /// Sets what was done with a meal on `day`, which must be `today` or the day before.
    public func mark(mealId: UUID, on day: LocalDate, as state: MealState, today: LocalDate, now: Date = .now)
        async throws
    {
        try await database.writer.write { db in
            try Self.mark(mealId: mealId, on: day, as: state, today: today, now: now, db)
        }
    }

    /// The write of `mark`, inside a transaction the caller owns. Marking reuses the day's row when there is one
    /// (live or deleted); unmarking soft-deletes every live row of the meal on the day (two devices may leave two).
    static func mark(
        mealId: UUID, on day: LocalDate, as state: MealState, today: LocalDate, now: Date, _ db: Database
    ) throws {
        guard day == today || day == today.adding(days: -1) else { throw MealError.notMarkable }
        guard let meal = try Meal.filter(Columns.id == mealId.sql).filter(Columns.deletedAt == nil).fetchOne(db)
        else { throw MealError.notMarkable }
        let stamp = now.roundedToMilliseconds
        let rows = try MealCheck.filter(Column("meal_id") == mealId.sql)
            .filter(Column("local_date") == day.description).order(Columns.createdAt, Columns.id).fetchAll(db)
        let live = rows.filter { $0.deletedAt == nil }
        if state == .pending {
            for var row in live {
                row.deletedAt = stamp
                row.updatedAt = stamp
                try row.update(db)
            }
            return
        }
        let free = state == .free
        if free {
            guard meal.allowsFree else { throw MealError.freeNotAllowed }
            // The meal's own free mark on this day does not count against itself.
            let others = try freeDates(athleteId: meal.athleteId, db, excluding: (mealId, day))
            guard Progression().dietFreeMealsLeft(others, on: day) > 0 else { throw MealError.noFreeMealsLeft }
        }
        guard var row = live.first ?? rows.first else {
            try MealCheck(
                id: UUIDv7.make(at: now), athleteId: meal.athleteId, mealId: mealId, localDate: day, free: free,
                createdAt: now
            ).insert(db)
            return
        }
        if row.deletedAt != nil || row.free != free {
            row.deletedAt = nil
            row.free = free
            row.updatedAt = stamp
            try row.update(db)
        }
        for var extra in live.dropFirst() {
            extra.deletedAt = stamp
            extra.updatedAt = stamp
            try extra.update(db)
        }
    }

    /// Dias completos, refeições livres and how many days each live meal was done.
    public func stats(athleteId: UUID) async throws -> DietStats {
        let progression = Progression()
        return try await database.writer.read { db in
            let rewards = progression.dietXP(try Self.dietDays(athleteId: athleteId, db)).rewards
            let checks = try Self.liveChecks(athleteId: athleteId, db)
            var days: [UUID: Set<LocalDate>] = [:]
            for check in checks { days[check.mealId, default: []].insert(check.localDate) }
            return DietStats(
                fullDays: rewards.filter { $0.kind == .full }.count,
                almostDays: rewards.filter { $0.kind == .almost }.count,
                perfectWeeks: rewards.filter { $0.kind == .week }.count,
                freeMeals: try Self.freeDates(athleteId: athleteId, db).count,
                meals: try Self.liveMeals(athleteId: athleteId, db)
                    .map { DietStats.MealCount(meal: $0, days: days[$0.id]?.count ?? 0) })
        }
    }

    /// Every day with a mark, as the XP sees it: the meals done and the meals planned on that day. A meal is planned
    /// on a day when it was marked on it, or when it already existed (created up to the day after, since yesterday
    /// can still be marked) and had not been removed by then. So a meal added to the diet later does not make the
    /// old days incomplete, and one removed later still counts on the days it was planned.
    static func dietDays(athleteId: UUID, _ db: Database, timeZone: TimeZone = .current) throws -> [DietDay] {
        let meals = try Meal.filter(Columns.athleteId == athleteId.sql).fetchAll(db)
        var done: [LocalDate: Set<UUID>] = [:]
        for check in try liveChecks(athleteId: athleteId, db) {
            done[check.localDate, default: []].insert(check.mealId)
        }
        return done.keys.sorted().map { day in
            let marked = done[day] ?? []
            let planned = meals.filter { meal in
                if marked.contains(meal.id) { return true }
                let created = LocalDate(meal.createdAt, in: timeZone)
                let removed = meal.deletedAt.map { LocalDate($0, in: timeZone) }
                return created <= day.adding(days: 1) && removed.map { $0 > day } ?? true
            }
            return DietDay(localDate: day, done: marked.count, total: planned.count)
        }
    }

    private static func liveMeals(athleteId: UUID, _ db: Database) throws -> [Meal] {
        try Meal.filter(Columns.athleteId == athleteId.sql).filter(Columns.deletedAt == nil)
            .order(Columns.position, Columns.createdAt, Columns.id).fetchAll(db)
    }

    private static func liveChecks(athleteId: UUID, _ db: Database) throws -> [MealCheck] {
        try MealCheck.filter(Columns.athleteId == athleteId.sql).filter(Columns.deletedAt == nil)
            .order(Column("local_date"), Columns.createdAt, Columns.id).fetchAll(db)
    }

    /// State of each marked meal on `day`. With two live rows of a meal (two devices), the first one written wins.
    private static func states(athleteId: UUID, on day: LocalDate, _ db: Database) throws -> [UUID: MealState] {
        var states: [UUID: MealState] = [:]
        for check in try liveChecks(athleteId: athleteId, db)
        where check.localDate == day && states[check.mealId] == nil {
            states[check.mealId] = check.free ? .free : .done
        }
        return states
    }

    /// One date per free meal, a meal counted once a day.
    private static func freeDates(
        athleteId: UUID, _ db: Database, excluding: (mealId: UUID, day: LocalDate)? = nil
    ) throws -> [LocalDate] {
        struct Key: Hashable {
            let mealId: UUID
            let day: LocalDate
        }
        var seen: [Key: Bool] = [:]
        for check in try liveChecks(athleteId: athleteId, db) {
            let key = Key(mealId: check.mealId, day: check.localDate)
            if seen[key] == nil { seen[key] = check.free }
        }
        return seen.filter { key, free in
            free && !(excluding.map { $0.mealId == key.mealId && $0.day == key.day } ?? false)
        }
        .map(\.key.day)
    }
}
