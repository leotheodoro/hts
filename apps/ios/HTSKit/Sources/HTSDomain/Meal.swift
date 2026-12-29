import Foundation

/// One food of a meal with its amount, as the diet shows it ("Ovos", "4 un."). Mirrors `MealItem` in the API.
public struct MealItem: Hashable, Sendable, Codable {
    public var name: String
    public var amount: String

    public init(name: String, amount: String) {
        self.name = name
        self.amount = amount
    }
}

/// A meal of the athlete's diet (docs/decisions/0049). Mirrors `meal` in the API.
public struct Meal: Identifiable, Hashable, Sendable, Codable {
    public var id: UUID
    public var athleteId: UUID
    public var name: String
    /// Order in the day.
    public var position: Int
    /// A free meal can take its place (lunch and dinner).
    public var allowsFree: Bool
    public var items: [MealItem]
    public var kcal: Int
    public var proteinG: Int
    public var carbG: Int
    public var fatG: Int
    public var createdAt: Date
    public var updatedAt: Date
    public var deletedAt: Date?

    public init(
        id: UUID, athleteId: UUID, name: String, position: Int, allowsFree: Bool = false, items: [MealItem] = [],
        kcal: Int = 0, proteinG: Int = 0, carbG: Int = 0, fatG: Int = 0, createdAt: Date, updatedAt: Date? = nil,
        deletedAt: Date? = nil
    ) {
        self.id = id
        self.athleteId = athleteId
        self.name = name
        self.position = position
        self.allowsFree = allowsFree
        self.items = items
        self.kcal = kcal
        self.proteinG = proteinG
        self.carbG = carbG
        self.fatG = fatG
        self.createdAt = createdAt.roundedToMilliseconds
        self.updatedAt = (updatedAt ?? createdAt).roundedToMilliseconds
        self.deletedAt = deletedAt?.roundedToMilliseconds
    }
}

/// A meal done on a local calendar day, as planned or as a free meal. Mirrors `meal_check` in the API.
public struct MealCheck: Identifiable, Hashable, Sendable, Codable {
    public var id: UUID
    public var athleteId: UUID
    public var mealId: UUID
    public var localDate: LocalDate
    /// The athlete ate a free meal in its place.
    public var free: Bool
    public var createdAt: Date
    public var updatedAt: Date
    public var deletedAt: Date?

    public init(
        id: UUID, athleteId: UUID, mealId: UUID, localDate: LocalDate, free: Bool = false, createdAt: Date,
        updatedAt: Date? = nil, deletedAt: Date? = nil
    ) {
        self.id = id
        self.athleteId = athleteId
        self.mealId = mealId
        self.localDate = localDate
        self.free = free
        self.createdAt = createdAt.roundedToMilliseconds
        self.updatedAt = (updatedAt ?? createdAt).roundedToMilliseconds
        self.deletedAt = deletedAt?.roundedToMilliseconds
    }
}
