import Foundation

/// Meals of one day: how many of the `total` planned were done; a free meal counts as done. Mirrors `DietDay` in
/// packages/progression.
public struct DietDay: Hashable, Sendable, Decodable {
    public let localDate: LocalDate
    public let done: Int
    public let total: Int

    public init(localDate: LocalDate, done: Int, total: Int) {
        self.localDate = localDate
        self.done = done
        self.total = total
    }
}

/// What one day, or one perfect week (dated on its Sunday), gives. Mirrors `DietReward`.
public struct DietReward: Hashable, Sendable, Decodable {
    public enum Kind: String, Sendable, Decodable {
        case full, almost, week
    }

    public let localDate: LocalDate
    public let kind: Kind
    public let athleteXP: Int
    public let vitalityXP: Int

    private enum CodingKeys: String, CodingKey {
        case localDate, kind
        case athleteXP = "athleteXp"
        case vitalityXP = "vitalityXp"
    }

    public init(localDate: LocalDate, kind: Kind, athleteXP: Int, vitalityXP: Int) {
        self.localDate = localDate
        self.kind = kind
        self.athleteXP = athleteXP
        self.vitalityXP = vitalityXP
    }
}

/// What the diet gives. Mirrors `DietXp`.
public struct DietXP: Hashable, Sendable, Decodable {
    public let rewards: [DietReward]
    public let athleteXP: Int
    public let vitalityXP: Int
    /// Days with every meal done.
    public let fullDays: Int

    private enum CodingKeys: String, CodingKey {
        case rewards, fullDays
        case athleteXP = "athleteXp"
        case vitalityXP = "vitalityXp"
    }

    public init(rewards: [DietReward], athleteXP: Int, vitalityXP: Int, fullDays: Int) {
        self.rewards = rewards
        self.athleteXP = athleteXP
        self.vitalityXP = vitalityXP
        self.fullDays = fullDays
    }
}

extension Progression {
    /// XP of the diet (docs/decisions/0049). A day with every meal done gives `fullDayXp` of athlete XP and of VIT;
    /// with exactly one missing, `almostDayXp`. A Monday-to-Sunday week with its 7 days full gives `perfectWeekXp` of
    /// athlete XP more, dated on the Sunday. A day without planned meals gives nothing; a date given twice counts its
    /// last entry. Rewards are ordered by date, the day before the week. Must match `dietXp` in packages/progression;
    /// both run packages/fixtures/diet-xp.json.
    public func dietXP(_ days: [DietDay]) -> DietXP {
        let diet = rules.diet
        var byDay: [LocalDate: DietDay] = [:]
        for day in days { byDay[day.localDate] = day }
        var rewards: [DietReward] = []
        var fullByWeek: [LocalDate: Int] = [:]
        var fullDays = 0
        for date in byDay.keys.sorted() {
            guard let day = byDay[date], day.total > 0 else { continue }
            let done = min(day.done, day.total)
            if done == day.total {
                fullDays += 1
                rewards.append(
                    DietReward(localDate: date, kind: .full, athleteXP: diet.fullDayXp, vitalityXP: diet.fullDayXp))
                let week = date.weekStart
                fullByWeek[week, default: 0] += 1
                if fullByWeek[week] == 7 {
                    rewards.append(
                        DietReward(
                            localDate: week.adding(days: 6), kind: .week, athleteXP: diet.perfectWeekXp, vitalityXP: 0))
                }
            } else if done >= 1, done == day.total - 1 {
                rewards.append(
                    DietReward(
                        localDate: date, kind: .almost, athleteXP: diet.almostDayXp, vitalityXP: diet.almostDayXp)
                )
            }
        }
        return DietXP(
            rewards: rewards,
            athleteXP: rewards.reduce(0) { $0 + $1.athleteXP },
            vitalityXP: rewards.reduce(0) { $0 + $1.vitalityXP },
            fullDays: fullDays)
    }

    /// Free meals still available in the Monday-to-Sunday week of `day`: `freeMealsPerWeek` minus the free meals
    /// already marked in that week (`freeDates`, one entry per free meal). Never below zero. Must match
    /// `dietFreeMealsLeft`; both run packages/fixtures/diet-free-meals.json.
    public func dietFreeMealsLeft(_ freeDates: [LocalDate], on day: LocalDate) -> Int {
        let week = day.weekStart
        return max(0, rules.diet.freeMealsPerWeek - freeDates.filter { $0.weekStart == week }.count)
    }
}
