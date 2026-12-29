import Foundation
import HTSDomain
import HTSPersistence
import Observation

/// Everything the Alimentação tab shows (docs/decisions/0049), derived from the records on every load.
@MainActor
@Observable
final class DietModel {
    private let database: AppDatabase
    private let athleteId: UUID

    /// The meals of the day on screen.
    private(set) var day: DietDaySummary?
    private(set) var stats: DietStats?
    /// The last mark failed to save.
    private(set) var markError = false
    /// The level-up the last mark caused, for the "Sistema" window (docs/decisions/0048). The screen clears it.
    private(set) var levelUp: LevelUp?
    /// A tap is being saved; a second tap waits for it (a double tap would show the window twice).
    private var marking = false

    init(database: AppDatabase, athleteId: UUID) {
        self.database = database
        self.athleteId = athleteId
    }

    func clearLevelUp() { levelUp = nil }

    /// What the day on screen gives: the XP of a full day, of a day with one meal missing, or nothing.
    var dayXP: Int {
        guard let day else { return 0 }
        return Progression().dietXP([DietDay(localDate: day.day, done: day.done, total: day.total)]).athleteXP
    }

    func load(day: LocalDate) async {
        let repository = MealRepository(database)
        self.day = try? await repository.day(athleteId: athleteId, day)
        stats = try? await repository.stats(athleteId: athleteId)
    }

    /// A tap on the card: a pending meal becomes done; a done or free one goes back to pending.
    @discardableResult
    func toggle(_ meal: MealSummary, today: LocalDate = .today) async -> Bool {
        await mark(meal, as: meal.state == .pending ? .done : .pending, today: today)
    }

    /// "Marcar como livre": the meal becomes a free meal, taking one of the week.
    @discardableResult
    func markFree(_ meal: MealSummary, today: LocalDate = .today) async -> Bool {
        await mark(meal, as: .free, today: today)
    }

    /// Saves the state and reloads. Returns whether it was saved; a tap that arrives while another is being saved is
    /// ignored. A mark that makes the athlete level up publishes `levelUp`; unmarking never does.
    private func mark(_ meal: MealSummary, as state: MealState, today: LocalDate) async -> Bool {
        guard !marking, let shown = day?.day else { return false }
        marking = true
        defer { marking = false }
        markError = false
        let change: ProgressService.Change?
        do {
            change = try await ProgressService(database).markMeal(
                athleteId: athleteId, mealId: meal.id, on: shown, as: state, today: today)
        } catch {
            markError = true
            await load(day: shown)
            return false
        }
        await load(day: shown)
        if state != .pending, let result = LevelUp(change: change) { levelUp = result }
        return true
    }
}
