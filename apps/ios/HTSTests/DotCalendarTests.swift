import HTSDomain
import Testing

@testable import HTS

@MainActor
@Suite struct DotCalendarTests {
    @Test func showsThreeMonthsAcrossTheYear() throws {
        let today = try #require(LocalDate("2027-01-15"))
        #expect(DotCalendar.months(until: today).map(\.description) == ["2026-11-01", "2026-12-01", "2027-01-01"])
    }

    @Test func monthsStartOnTheirWeekday() throws {
        // 1 December 2026 is a Tuesday: one empty cell after Monday.
        let cells = DotCalendar.cells(of: try #require(LocalDate("2026-12-01")))
        #expect(cells.prefix(2).map { $0?.day } == [nil, 1])
        #expect(cells.count == 32)
        // 1 February 2027 is a Monday.
        #expect(DotCalendar.cells(of: try #require(LocalDate("2027-02-01"))).count == 28)
    }
}
