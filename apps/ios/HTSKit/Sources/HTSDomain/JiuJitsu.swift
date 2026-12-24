import Foundation

/// What a manual jiu-jitsu log gives: athlete XP and attribute XP (PER above all). Mirrors `JiuJitsuXp` in
/// packages/progression.
public struct JiuJitsuXP: Hashable, Sendable, Decodable {
    public let xp: Int
    /// The five attributes; 0 when nothing.
    public let attributes: [Attribute: Int]

    public init(xp: Int, attributes: [Attribute: Int]) {
        self.xp = xp
        self.attributes = attributes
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
            attributes: Dictionary(
                uniqueKeysWithValues: Attribute.allCases.map { ($0, blocks * (jiu.attributes[$0] ?? 0)) }))
    }
}
