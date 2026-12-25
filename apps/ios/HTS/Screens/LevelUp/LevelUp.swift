import Foundation
import HTSDomain

/// One rise of the athlete's level, as the "Sistema" window shows it (docs/decisions/0048). Built from the progress
/// before and after a write; never stored.
struct LevelUp: Hashable, Identifiable {
    struct AttributeGain: Hashable {
        let attribute: Attribute
        /// XP this event gave.
        let xp: Int
        /// Level and place inside it after the event.
        let level: Int
        let fraction: Double
    }

    struct NextRank: Hashable {
        let rank: Rank
        let xpMissing: Int
    }

    /// Fresh for each value, so the same rise can be presented again.
    let id = UUID()
    let levelBefore: Int
    let level: Int
    /// Only when the rank changed.
    let newRank: Rank?
    /// The attributes that gained XP, in the FOR, AGI, PER, VIT, INT order.
    let attributes: [AttributeGain]
    /// Nil at rank S.
    let nextRank: NextRank?

    /// Nil when the level did not rise. A jump of more than one level shows the first and the last.
    init?(
        before: ProgressHistory, after: ProgressHistory, attributesBefore: [Attribute: AttributeLevel],
        attributesAfter: [Attribute: AttributeLevel], progression: Progression = Progression()
    ) {
        guard after.level > before.level else { return nil }
        levelBefore = before.level
        level = after.level
        newRank = after.rank == before.rank ? nil : after.rank
        attributes = Attribute.allCases.compactMap { attribute in
            guard let now = attributesAfter[attribute] else { return nil }
            let gained = now.xp - (attributesBefore[attribute]?.xp ?? 0)
            guard gained > 0 else { return nil }
            return AttributeGain(
                attribute: attribute, xp: gained, level: now.level,
                fraction: progression.levelProgress(xp: now.xp).fraction)
        }
        // Same rule as the rank ladder of the Progresso page: a rank starts when the level before it ends.
        let ranks = progression.rules.ranks
        if let index = ranks.firstIndex(of: after.rank), index + 1 < ranks.count {
            let next = ranks[index + 1]
            nextRank = NextRank(
                rank: next, xpMissing: max(progression.xpToComplete(level: next.minLevel - 1) - after.totalXp, 0))
        } else {
            nextRank = nil
        }
    }
}
