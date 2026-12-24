/// The kind of work a block's sets are: what the block stores. Raw values match the Postgres enum `attribute`
/// and the column `block.attributes`, which keep their names (docs/decisions/0046). The athlete's attributes are
/// derived from it by weight: see `Attribute`.
public enum Stimulus: String, Codable, Sendable, CaseIterable, CodingKeyRepresentable {
    /// Força
    case strength
    /// Potência
    case power
    /// Cardio
    case conditioning
    /// Core
    case core
    /// Mobilidade
    case mobility
}

public enum ArcKind: String, Codable, Sendable, CaseIterable {
    case normal
    /// Véspera and other one-off arcs.
    case special
    /// Manutenção: no duration, counts for the streak.
    case filler
}

public enum ArcStatus: String, Codable, Sendable, CaseIterable {
    case queued
    case current
    case completed
}

public enum BlockKind: String, Codable, Sendable, CaseIterable {
    case activation
    case strength
    case combo
    case chainedCombo = "chained_combo"
    case fightRound = "fight_round"
    case conditioning
    case core
    case mobility
    case cardio
}

public enum ExerciseUnit: String, Codable, Sendable, CaseIterable {
    case reps
    case seconds
    case meters
    case minutes
    /// Calories on a bike or rower (#216), kept in `LoggedSet.reps` as minutes are kept in `seconds`.
    case calories
}
