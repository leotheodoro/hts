import Foundation
import HTSDomain
import HTSPersistence
import Observation

/// Everything the Home tab shows, derived from the records on every load.
@MainActor
@Observable
final class HomeModel {
    struct NextWorkout {
        let arc: Arc
        /// The active season ("Jiu-Jitsu").
        var seasonName: String?
        let plan: TemplatePlan
        let completed: Int
        let total: Int?
    }

    private(set) var history: ProgressHistory?
    private(set) var next: NextWorkout?
    /// The current arc while it is paused (#222): no next workout until it is resumed.
    private(set) var pausedArc: Arc?
    private(set) var streak: Streak?
    private(set) var battle: Battle?
    /// Active habits in creation order, with today's mark.
    private(set) var habits: [HabitSummary] = []
    var weekDone: Int { streak?.thisWeek.done ?? 0 }
    private(set) var weekGoal = 0

    private let database: AppDatabase
    private let athleteId: UUID

    init(database: AppDatabase, athleteId: UUID) {
        self.database = database
        self.athleteId = athleteId
    }

    private func loadHabits(today: LocalDate) async {
        habits = (try? await HabitRepository(database).active(athleteId: athleteId, today: today)) ?? []
    }

    /// The last mark or unmark failed to save (the card shows an error line).
    private(set) var habitError = false

    /// Marks or unmarks today for a habit and reloads the list. Returns whether the change was saved.
    @discardableResult
    func toggle(_ habitId: UUID, today: LocalDate = .today) async -> Bool {
        habitError = false
        let repository = HabitRepository(database)
        do {
            let current = try await repository.active(athleteId: athleteId, today: today)
            guard let habit = current.first(where: { $0.id == habitId }) else { return false }
            try await repository.setDone(habitId: habitId, on: today, done: !habit.doneToday, today: today)
        } catch {
            habitError = true
            return false
        }
        await loadHabits(today: today)
        return true
    }

    var levelProgress: Progression.LevelProgress? {
        history.map { Progression().levelProgress(xp: $0.totalXp) }
    }

    func load(today: LocalDate = .today, now: Date = .now) async {
        // A new month moves the current arc of a season past its initial arcs (#210).
        try? await SeasonService(database).alignMonthlyArc(athleteId: athleteId, now: now)
        try? await SeasonService(database).alignStartDate(athleteId: athleteId, now: now)
        history = try? await ProgressService(database).history(athleteId: athleteId).history
        streak = try? await ProgressService(database).streak(athleteId: athleteId, today: today)
        battle = try? await BattleRepository(database).current(athleteId: athleteId, today: today)
        await loadHabits(today: today)
        let plans = PlanRepository(database)
        guard let arc = try? await plans.currentArc(athleteId: athleteId),
            let plan = try? await plans.plan(arcId: arc.id)
        else {
            next = nil
            pausedArc = nil
            weekGoal = streak?.thisWeek.goal ?? 0
            return
        }
        let schedule = ArcSchedule(plan)
        weekGoal = schedule.weeklyGoal
        pausedArc = schedule.isPaused ? arc : nil
        guard !schedule.isPaused else {
            next = nil
            return
        }
        let last = try? await SessionRepository(database).lastLetter(arcId: arc.id)
        let completed =
            (try? await ArcService(database).summaries(athleteId: athleteId, seasonId: arc.seasonId))?
            .first { $0.arc.id == arc.id }?.completedSessions ?? 0
        if let letter = schedule.next(after: last),
            let template = plan.templates.first(where: { $0.template.letter == letter })
        {
            let season = try? await SeasonService(database).activeSeason(athleteId: athleteId)
            next = NextWorkout(
                arc: arc, seasonName: season?.name, plan: template, completed: completed, total: schedule.totalSessions)
        } else {
            next = nil
        }
    }
}
