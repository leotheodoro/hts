import Foundation
import HTSDomain
import HTSPersistence
import Testing

@testable import HTS

@MainActor
@Suite struct ProgressModelTests {
    /// Level 3 (412 XP): E is the current rank, D is next and starts when level 4 ends (864 XP).
    @Test func theLadderMarksTheCurrentAndTheNextRank() {
        let ladder = ProgressModel.ladder(totalXp: 412)
        #expect(ladder.map(\.rank.id) == [.e, .d, .c, .b, .a, .s])
        #expect(ladder.map(\.state) == [.current, .next(xpMissing: 452), .locked, .locked, .locked, .locked])
    }

    /// 10 XP before level 30: A is current and S is next.
    @Test func justBeforeLevelThirtySIsNext() {
        let ladder = ProgressModel.ladder(totalXp: 16_856)
        #expect(ladder.map(\.state) == [.reached, .reached, .reached, .reached, .current, .next(xpMissing: 10)])
    }

    /// S is the top for good: at level 30, at the end of level 99 (106384 XP) and far past it.
    @Test(arguments: [16_866, 106_384, 424_349])
    func onceSEveryOtherRankIsReached(totalXp: Int) {
        let ladder = ProgressModel.ladder(totalXp: totalXp)
        #expect(ladder.map(\.state) == [.reached, .reached, .reached, .reached, .reached, .current])
    }

    @Test func eachAttributeShowsItsChangeOverTheMonth() {
        let now: [Attribute: AttributeLevel] = [
            .vitality: AttributeLevel(xp: 900, level: 7), .strength: AttributeLevel(xp: 400, level: 4),
        ]
        let before: [Attribute: AttributeLevel] = [.vitality: AttributeLevel(xp: 500, level: 5)]
        let rows = ProgressModel.attributeRows(now: now, before: before)
        // Always the five, in the FOR, AGI, PER, VIT, INT order.
        #expect(rows.map(\.attribute) == [.strength, .agility, .perception, .vitality, .intelligence])
        let vitality = rows.first { $0.attribute == .vitality }
        #expect(vitality?.level == 7)
        #expect(vitality?.change == 2)
        #expect(vitality?.levelBefore == 5)
        #expect(rows.first { $0.attribute == .strength }?.change == 3)
        // Nothing feeds INT yet: it still shows, at level 1.
        let intelligence = rows.first { $0.attribute == .intelligence }
        #expect(intelligence?.level == 1)
        #expect(intelligence?.change == 0)
    }

    /// The model reads the records: 30 days ago is measured from `now`.
    @Test func loadComparesWithThirtyDaysAgo() async throws {
        let database = try AppDatabase.inMemory()
        let athlete = try await AthleteRepository(database).ensureLocalAthlete(displayName: "Leo")
        let start = Date(timeIntervalSince1970: 1_794_142_800)
        let run = ImportedActivity(
            id: UUID(), athleteId: athlete.id, source: "garmin", externalId: "run", activityType: "RUNNING",
            startedAt: start, durationSeconds: 3600, createdAt: start)
        try await database.writer.write { try run.insert($0) }
        let model = ProgressModel(database: database, athleteId: athlete.id)

        await model.load(now: start.addingTimeInterval(10 * 86_400))
        let recent = model.attributes.first { $0.attribute == .agility }
        #expect((model.history?.totalXp ?? 0) == 300)
        #expect(recent?.levelBefore == 1)
        #expect((recent?.change ?? 0) > 0)

        await model.load(now: start.addingTimeInterval(31 * 86_400))
        #expect(model.attributes.first { $0.attribute == .agility }?.change == 0)
        #expect(model.attributes.count == 5)
    }
}
