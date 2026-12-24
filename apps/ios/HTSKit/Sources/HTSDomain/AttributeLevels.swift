/// The athlete's attributes (FOR, AGI, PER, VIT, INT), in the order they are shown. Derived from stimuli,
/// jiu-jitsu logs and habit cycles by weight; never stored (docs/decisions/0046).
public enum Attribute: String, Codable, Sendable, CaseIterable, CodingKeyRepresentable {
    /// FOR
    case strength
    /// AGI
    case agility
    /// PER
    case perception
    /// VIT
    case vitality
    /// INT
    case intelligence
}

/// A completed or open set as the attributes see it. Mirrors `AttributeSet` in packages/progression.
public struct AttributeSet: Hashable, Sendable, Decodable {
    public let stimuli: [Stimulus]
    public let completed: Bool

    public init(stimuli: [Stimulus], completed: Bool) {
        self.stimuli = stimuli
        self.completed = completed
    }
}

public struct AttributeLevel: Hashable, Sendable, Decodable {
    public let xp: Int
    public let level: Int

    public init(xp: Int, level: Int) {
        self.xp = xp
        self.level = level
    }
}

extension Progression {
    /// Attribute XP of one completed set of these stimuli: per attribute, the largest weight, never the sum. Always
    /// the five attributes. Must match `stimulusWeights` in packages/progression.
    public func stimulusWeights(_ stimuli: [Stimulus]) -> [Attribute: Int] {
        var weights = Dictionary(uniqueKeysWithValues: Attribute.allCases.map { ($0, 0) })
        for stimulus in stimuli {
            for (attribute, weight) in rules.attributes.stimulus[stimulus] ?? [:] {
                weights[attribute] = max(weights[attribute] ?? 0, weight)
            }
        }
        return weights
    }

    /// Each attribute has its own level on the athlete's curve, without a cap (docs/decisions/0023): every completed
    /// set gives the weights of its block's stimuli; `extra` adds what activities, jiu-jitsu logs and habit cycles
    /// give. Must match `attributeLevels` in packages/progression; both run packages/fixtures/attribute-levels.json.
    public func attributeLevels(
        _ sets: [AttributeSet], extra: [[Attribute: Int]] = []
    ) -> [Attribute: AttributeLevel] {
        var xp = Dictionary(uniqueKeysWithValues: Attribute.allCases.map { ($0, 0) })
        for set in sets where set.completed {
            for (attribute, weight) in stimulusWeights(set.stimuli) { xp[attribute, default: 0] += weight }
        }
        for entry in extra {
            for (attribute, value) in entry { xp[attribute, default: 0] += value }
        }
        return xp.mapValues { AttributeLevel(xp: $0, level: level(forXP: $0)) }
    }
}
