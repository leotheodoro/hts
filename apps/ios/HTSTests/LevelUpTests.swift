import Foundation
import HTSDomain
import Testing

@testable import HTS

/// What the "Sistema" window shows when the level rises (docs/decisions/0048).
@Suite struct LevelUpTests {
    let progression = Progression()

    func history(_ xp: Int) -> ProgressHistory { progression.history([], extraXP: xp) }
    func attribute(_ xp: Int) -> AttributeLevel { AttributeLevel(xp: xp, level: progression.level(forXP: xp)) }

    func levelUp(
        _ before: Int, _ after: Int, attributesBefore: [Attribute: AttributeLevel] = [:],
        attributesAfter: [Attribute: AttributeLevel] = [:]
    ) -> LevelUp? {
        LevelUp(
            before: history(before), after: history(after), attributesBefore: attributesBefore,
            attributesAfter: attributesAfter)
    }

    @Test func noLevelUpIsNil() {
        #expect(levelUp(10, 20) == nil)
        #expect(levelUp(500, 10) == nil)
    }

    @Test func simpleLevelUp() throws {
        let end = progression.xpToComplete(level: 1)
        let result = try #require(levelUp(end - 1, end))
        #expect(result.levelBefore == 1)
        #expect(result.level == 2)
        #expect(result.newRank == nil)
    }

    @Test func jumpOfTwoLevels() throws {
        let result = try #require(levelUp(0, progression.xpToComplete(level: 2)))
        #expect(result.levelBefore == 1)
        #expect(result.level == 3)
    }

    @Test func newRankOnlyWhenItChanges() throws {
        let toD = try #require(levelUp(progression.xpToComplete(level: 4) - 1, progression.xpToComplete(level: 4)))
        #expect(toD.level == 5)
        #expect(toD.newRank?.id == .d)
        let insideD = try #require(levelUp(progression.xpToComplete(level: 5) - 1, progression.xpToComplete(level: 5)))
        #expect(insideD.newRank == nil)
    }

    @Test func attributesOnlyWithGainInOrder() throws {
        let end = progression.xpToComplete(level: 1)
        let result = try #require(
            levelUp(
                end - 1, end, attributesBefore: [.vitality: attribute(100)],
                attributesAfter: [.vitality: attribute(170), .strength: attribute(30), .agility: attribute(0)]))
        #expect(result.attributes.map(\.attribute) == [.strength, .vitality])
        #expect(result.attributes.map(\.xp) == [30, 70])
        #expect(result.attributes[1].level == progression.level(forXP: 170))
        #expect(result.attributes[1].fraction == progression.levelProgress(xp: 170).fraction)
    }

    @Test func nextRankSaysWhatIsMissing() throws {
        let xp = progression.xpToComplete(level: 4)
        let result = try #require(levelUp(xp - 1, xp))
        #expect(result.nextRank?.rank.id == .c)
        #expect(result.nextRank?.xpMissing == progression.xpToComplete(level: 9) - xp)
    }

    @Test func rankSHasNoNextRank() throws {
        let xp = progression.xpToComplete(level: 29)
        let result = try #require(levelUp(xp - 1, xp))
        #expect(result.newRank?.id == .s)
        #expect(result.nextRank == nil)
    }

    @Test func twoValuesOfTheSameLevelUpAreDifferentItems() throws {
        let end = progression.xpToComplete(level: 1)
        #expect(try #require(levelUp(end - 1, end)).id != (try #require(levelUp(end - 1, end))).id)
    }
}
