import Foundation

/// A daily habit the athlete ticks off. Mirrors `habit` in the API.
public struct Habit: Identifiable, Hashable, Sendable, Codable {
    public var id: UUID
    public var athleteId: UUID
    public var name: String
    public var createdAt: Date
    public var updatedAt: Date
    public var deletedAt: Date?

    public init(
        id: UUID, athleteId: UUID, name: String, createdAt: Date, updatedAt: Date? = nil, deletedAt: Date? = nil
    ) {
        self.id = id
        self.athleteId = athleteId
        self.name = name
        self.createdAt = createdAt.roundedToMilliseconds
        self.updatedAt = (updatedAt ?? createdAt).roundedToMilliseconds
        self.deletedAt = deletedAt?.roundedToMilliseconds
    }
}

/// One tick of a habit on a local calendar day. Mirrors `habit_check` in the API.
public struct HabitCheck: Identifiable, Hashable, Sendable, Codable {
    public var id: UUID
    public var athleteId: UUID
    public var habitId: UUID
    public var localDate: LocalDate
    public var createdAt: Date
    public var updatedAt: Date
    public var deletedAt: Date?

    public init(
        id: UUID, athleteId: UUID, habitId: UUID, localDate: LocalDate, createdAt: Date, updatedAt: Date? = nil,
        deletedAt: Date? = nil
    ) {
        self.id = id
        self.athleteId = athleteId
        self.habitId = habitId
        self.localDate = localDate
        self.createdAt = createdAt.roundedToMilliseconds
        self.updatedAt = (updatedAt ?? createdAt).roundedToMilliseconds
        self.deletedAt = deletedAt?.roundedToMilliseconds
    }
}
