import Foundation
import GRDB
import HTSDomain

public enum JiuJitsuError: Error, Equatable {
    case invalidDuration
    case invalidDay
}

/// Jiu-jitsu classes the athlete logs by hand (docs/decisions/0040). There is no edit: a wrong log is deleted and
/// logged again.
public struct JiuJitsuRepository: Sendable {
    /// Days back from today that can still be logged.
    static let maxDaysBack = 7

    private let database: AppDatabase

    public init(_ database: AppDatabase) {
        self.database = database
    }

    /// Logs a class of `minutes` on `day`, which is `today` or up to seven days before it.
    public func record(
        athleteId: UUID, on day: LocalDate, minutes: Int, today: LocalDate, now: Date = .now
    ) async throws -> JiuJitsuTraining {
        try await database.writer.write { db in
            try Self.record(athleteId: athleteId, on: day, minutes: minutes, today: today, now: now, db)
        }
    }

    /// The write of `record`, inside a transaction the caller owns.
    static func record(
        athleteId: UUID, on day: LocalDate, minutes: Int, today: LocalDate, now: Date, _ db: Database
    ) throws -> JiuJitsuTraining {
        let rules = Progression().rules.jiuJitsu
        guard (rules.blockMinutes...rules.maxMinutes).contains(minutes), minutes % rules.blockMinutes == 0
        else { throw JiuJitsuError.invalidDuration }
        guard day <= today, day >= today.adding(days: -Self.maxDaysBack) else { throw JiuJitsuError.invalidDay }
        let training = JiuJitsuTraining(
            id: UUIDv7.make(at: now), athleteId: athleteId, localDate: day, durationMinutes: minutes, createdAt: now)
        try training.insert(db)
        return training
    }

    /// Soft-deletes the log; a missing one is ignored.
    public func delete(_ id: UUID, now: Date = .now) async throws {
        try await database.writer.write { db in
            guard
                var training = try JiuJitsuTraining.filter(Columns.id == id.sql).filter(Columns.deletedAt == nil)
                    .fetchOne(db)
            else { return }
            training.deletedAt = now.roundedToMilliseconds
            training.updatedAt = now.roundedToMilliseconds
            try training.update(db)
        }
    }

    /// Live logs, most recent first.
    public func trainings(athleteId: UUID) async throws -> [JiuJitsuTraining] {
        try await database.writer.read { db in try Self.trainings(athleteId: athleteId, db) }
    }

    static func trainings(athleteId: UUID, _ db: Database) throws -> [JiuJitsuTraining] {
        try JiuJitsuTraining.filter(Columns.athleteId == athleteId.sql).filter(Columns.deletedAt == nil)
            .order(Column("local_date").desc, Columns.createdAt.desc, Columns.id.desc).fetchAll(db)
    }
}
