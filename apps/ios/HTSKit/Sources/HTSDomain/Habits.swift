import Foundation

/// A day a habit was marked. Mirrors `HabitCheckDay` in packages/progression.
public struct HabitCheckDay: Hashable, Sendable, Decodable {
    public let habitId: UUID
    public let localDate: LocalDate

    public init(habitId: UUID, localDate: LocalDate) {
        self.habitId = habitId
        self.localDate = localDate
    }
}

/// A closed cycle: the habit reached a multiple of `cycleDays` consecutive days on `localDate`. Mirrors `HabitCycle`.
public struct HabitCycle: Hashable, Sendable, Decodable {
    public let habitId: UUID
    public let localDate: LocalDate
    public let disciplineXP: Int
    public let athleteXP: Int

    private enum CodingKeys: String, CodingKey {
        case habitId, localDate
        case disciplineXP = "disciplineXp"
        case athleteXP = "athleteXp"
    }

    public init(habitId: UUID, localDate: LocalDate, disciplineXP: Int, athleteXP: Int) {
        self.habitId = habitId
        self.localDate = localDate
        self.disciplineXP = disciplineXP
        self.athleteXP = athleteXP
    }
}

/// What habit checks give. Mirrors `HabitXp`.
public struct HabitXP: Hashable, Sendable, Decodable {
    public let cycles: [HabitCycle]
    public let disciplineXP: Int
    public let athleteXP: Int

    private enum CodingKeys: String, CodingKey {
        case cycles
        case disciplineXP = "disciplineXp"
        case athleteXP = "athleteXp"
    }

    public init(cycles: [HabitCycle], disciplineXP: Int, athleteXP: Int) {
        self.cycles = cycles
        self.disciplineXP = disciplineXP
        self.athleteXP = athleteXP
    }
}

/// Streak of one habit. Mirrors `HabitStreak`.
public struct HabitStreak: Hashable, Sendable, Decodable {
    public let current: Int
    public let best: Int

    public init(current: Int, best: Int) {
        self.current = current
        self.best = best
    }
}

extension Progression {
    /// DIS and athlete XP of habit checks. In each run of consecutive marked days of a habit, day n closes a cycle
    /// when n is a multiple of `cycleDays`; from `multiplierFromDay` a cycle is worth `multiplier` times. Cycles are
    /// ordered by date, then habit. Must match `habitXp` in packages/progression; both run
    /// packages/fixtures/habit-xp.json.
    public func habitXP(_ checks: [HabitCheckDay]) -> HabitXP {
        let rules = rules.habit
        var byHabit: [UUID: [LocalDate]] = [:]
        for check in checks { byHabit[check.habitId, default: []].append(check.localDate) }
        var cycles: [HabitCycle] = []
        for (habitId, dates) in byHabit {
            for run in Self.consecutiveRuns(dates) {
                for (index, localDate) in run.enumerated() {
                    let n = index + 1
                    guard n % rules.cycleDays == 0 else { continue }
                    let factor = n >= rules.multiplierFromDay ? rules.multiplier : 1
                    cycles.append(
                        HabitCycle(
                            habitId: habitId, localDate: localDate,
                            disciplineXP: rules.disciplineXp * factor, athleteXP: rules.athleteXp * factor))
                }
            }
        }
        // Same order as the TS side: date, then the lower-case id text.
        cycles.sort {
            ($0.localDate, $0.habitId.uuidString.lowercased()) < ($1.localDate, $1.habitId.uuidString.lowercased())
        }
        return HabitXP(
            cycles: cycles,
            disciplineXP: cycles.reduce(0) { $0 + $1.disciplineXP },
            athleteXP: cycles.reduce(0) { $0 + $1.athleteXP })
    }

    /// Consecutive marked days ending today or yesterday (today unmarked does not break it), and the best run.
    /// Must match `habitStreak`; both run packages/fixtures/habit-streak.json.
    public func habitStreak(_ dates: [LocalDate], today: LocalDate) -> HabitStreak {
        let runs = Self.consecutiveRuns(dates)
        let best = runs.map(\.count).max() ?? 0
        guard let last = runs.last, let lastDate = last.last, lastDate.days(to: today) <= 1 else {
            return HabitStreak(current: 0, best: best)
        }
        return HabitStreak(current: last.count, best: best)
    }

    /// Distinct dates in ascending order, split into runs of consecutive days.
    private static func consecutiveRuns(_ dates: [LocalDate]) -> [[LocalDate]] {
        var runs: [[LocalDate]] = []
        for date in Set(dates).sorted() {
            if let previous = runs.last?.last, previous.days(to: date) == 1 {
                runs[runs.count - 1].append(date)
            } else {
                runs.append([date])
            }
        }
        return runs
    }
}
