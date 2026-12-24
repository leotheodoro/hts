import Foundation
import GRDB
import HTSDomain
import Testing

@testable import HTSPersistence

/// What a block stores is a `Stimulus` in code, but its stored and synced names stay "attributes" and
/// "default_attribute" (docs/decisions/0046): no migration, and data written by older builds still reads.
@Suite struct StimulusCodingTests {
    let now = Date(timeIntervalSince1970: 1_794_000_000)

    @Test func anExerciseRoundTripsThroughDefaultAttribute() async throws {
        let database = try AppDatabase.inMemory()
        let athlete = try await AthleteRepository(database).ensureLocalAthlete(displayName: "Leo")
        let exercise = Exercise(
            id: UUIDv7.make(at: now), athleteId: athlete.id, name: "Ponte", defaultStimulus: .mobility, createdAt: now)
        try await database.writer.write { try exercise.insert($0) }
        let (raw, fetched) = try await database.writer.read { db in
            (
                try String.fetchOne(db, sql: "SELECT default_attribute FROM exercise"),
                try Exercise.fetchOne(db)
            )
        }
        #expect(raw == "mobility")
        #expect(fetched?.defaultStimulus == .mobility)
    }

    @Test func blocksAndExercisesKeepTheirJSONKeys() throws {
        let id = UUIDv7.make(at: now)
        let block = Block(
            id: id, athleteId: id, workoutTemplateId: id, kind: .combo, stimuli: [.conditioning, .core], position: 0,
            createdAt: now)
        let blockJSON = try #require(
            try JSONSerialization.jsonObject(with: JSONEncoder().encode(block)) as? [String: Any])
        #expect(blockJSON["attributes"] as? [String] == ["conditioning", "core"])
        #expect(blockJSON["stimuli"] == nil)
        let exercise = Exercise(id: id, athleteId: id, name: "Ponte", defaultStimulus: .mobility, createdAt: now)
        let exerciseJSON = try #require(
            try JSONSerialization.jsonObject(with: JSONEncoder().encode(exercise)) as? [String: Any])
        #expect(exerciseJSON["defaultAttribute"] as? String == "mobility")
        #expect(exerciseJSON["defaultStimulus"] == nil)
    }

    /// A snapshot written before the rename (JSON key "attributes") decodes, and is written back the same way.
    @Test func anOldPlanSnapshotBlockDecodes() throws {
        let json = #"""
            {"blockId":"019b0000-0000-7000-8000-000000000001","kind":"combo","attributes":["power","core"],
             "durationMinutes":null,"exercises":[]}
            """#
        let block = try JSONDecoder().decode(PlanSnapshot.Block.self, from: Data(json.utf8))
        #expect(block.stimuli == [.power, .core])
        let encoded = try #require(
            try JSONSerialization.jsonObject(with: JSONEncoder().encode(block)) as? [String: Any])
        #expect(encoded["attributes"] as? [String] == ["power", "core"])
        #expect(encoded["stimuli"] == nil)
    }
}
