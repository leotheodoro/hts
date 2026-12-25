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

// MARK: - Words

extension LevelUp {
    /// A new rank is the bigger news, so it takes the title.
    var title: String {
        newRank == nil ? String(localized: "Você subiu de nível") : String(localized: "Você subiu de rank")
    }

    /// What VoiceOver says when the window opens.
    var announcement: String {
        var parts = [title, String(localized: "Nível \(level)")]
        if let newRank { parts.append(newRank.label) }
        return parts.map { "\($0)." }.joined(separator: " ")
    }

    /// "Faltam 1.576 XP para o Rank C"; nil at rank S.
    var nextRankLine: String? {
        guard let nextRank else { return nil }
        let missing = nextRank.xpMissing.formatted(.number.locale(Locale(identifier: "pt_BR")))
        return String(localized: "Faltam \(missing) XP para o \(nextRank.rank.label)")
    }
}

// MARK: - Demo

#if DEBUG
    extension LevelUp {
        /// `-HTSDemoLevelUp YES` opens the window over the Home with sample data; `-HTSDemoLevelUp rank` shows the
        /// variant with a new rank (screenshots).
        static var requestedDemo: LevelUp? {
            guard let value = UserDefaults.standard.string(forKey: "HTSDemoLevelUp") else { return nil }
            return demo(rank: value == "rank")
        }

        /// Level 5 to 6 inside rank D, or level 4 to 5 reaching rank D, after a strength workout.
        static func demo(rank: Bool) -> LevelUp {
            let progression = Progression()
            let end = progression.xpToComplete(level: rank ? 4 : 5)
            func attribute(_ xp: Int) -> AttributeLevel { AttributeLevel(xp: xp, level: progression.level(forXP: xp)) }
            let before = progression.history([], extraXP: end - 40)
            let after = progression.history([], extraXP: end + 120)
            guard
                let levelUp = LevelUp(
                    before: before, after: after,
                    attributesBefore: [.strength: attribute(520), .vitality: attribute(610)],
                    attributesAfter: [.strength: attribute(680), .vitality: attribute(706)])
            else { fatalError("the demo level-up must cross a level") }
            return levelUp
        }
    }
#endif
