import Foundation

/// What a manual jiu-jitsu log gives. Mirrors `JiuJitsuXp` in packages/progression. TÉC (`technique`) is not an
/// `Attribute`: like DIS it lives outside the training enum.
public struct JiuJitsuXP: Hashable, Sendable, Decodable {
    public let xp: Int
    public let conditioningXP: Int
    public let techniqueXP: Int

    private enum CodingKeys: String, CodingKey {
        case xp
        case conditioningXP = "conditioningXp"
        case techniqueXP = "techniqueXp"
    }

    public init(xp: Int, conditioningXP: Int, techniqueXP: Int) {
        self.xp = xp
        self.conditioningXP = conditioningXP
        self.techniqueXP = techniqueXP
    }
}

extension Progression {
    /// XP of a jiu-jitsu log. Only complete blocks of `blockMinutes` count, up to `maxMinutes`. Must match
    /// `jiuJitsuXp` in packages/progression; both run packages/fixtures/jiu-jitsu-xp.json.
    public func jiuJitsuXP(minutes: Int) -> JiuJitsuXP {
        let jiu = rules.jiuJitsu
        let blocks = min(max(minutes, 0), jiu.maxMinutes) / jiu.blockMinutes
        return JiuJitsuXP(
            xp: blocks * jiu.athleteXp,
            conditioningXP: blocks * jiu.conditioningXp,
            techniqueXP: blocks * jiu.techniqueXp)
    }
}
