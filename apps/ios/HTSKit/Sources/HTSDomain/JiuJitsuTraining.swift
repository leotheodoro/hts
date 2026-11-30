import Foundation

/// A jiu-jitsu class the athlete logged by hand. Mirrors `jiu_jitsu_training` in the API.
public struct JiuJitsuTraining: Identifiable, Hashable, Sendable, Codable {
    public var id: UUID
    public var athleteId: UUID
    public var localDate: LocalDate
    public var durationMinutes: Int
    public var createdAt: Date
    public var updatedAt: Date
    public var deletedAt: Date?

    public init(
        id: UUID, athleteId: UUID, localDate: LocalDate, durationMinutes: Int, createdAt: Date,
        updatedAt: Date? = nil, deletedAt: Date? = nil
    ) {
        self.id = id
        self.athleteId = athleteId
        self.localDate = localDate
        self.durationMinutes = durationMinutes
        self.createdAt = createdAt.roundedToMilliseconds
        self.updatedAt = (updatedAt ?? createdAt).roundedToMilliseconds
        self.deletedAt = deletedAt?.roundedToMilliseconds
    }
}
