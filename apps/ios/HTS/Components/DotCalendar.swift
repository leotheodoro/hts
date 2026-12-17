import HTSDesign
import HTSDomain
import SwiftUI

/// The last three months as dots, one per day: bigger and `primary` on the days trained, dimmed ahead of today.
struct DotCalendar: View {
    let trained: Set<LocalDate>
    var today: LocalDate = .today

    var body: some View {
        HStack(alignment: .top, spacing: HTSSpacing.space6) {
            ForEach(Self.months(until: today), id: \.self) { first in
                VStack(spacing: HTSSpacing.space3) {
                    Text(Self.name(of: first))
                        .htsTextStyle(.label).foregroundStyle(Color.hts.primary)
                    LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 0), count: 7), spacing: 0) {
                        ForEach(Array(Self.cells(of: first).enumerated()), id: \.offset) { _, day in
                            dot(day).frame(height: HTSSpacing.space3)
                        }
                    }
                }
                .frame(maxWidth: .infinity)
            }
        }
        .accessibilityElement()
        .accessibilityLabel(Text("Dias treinados nos últimos 3 meses"))
        .accessibilityValue(Text(verbatim: "\(trainedCount)"))
    }

    @ViewBuilder private func dot(_ day: LocalDate?) -> some View {
        if let day {
            let done = trained.contains(day)
            Circle()
                .fill(done ? Color.hts.primary : Color.hts.lineStrong)
                .opacity(!done && day > today ? HTSOpacity.locked : 1)
                .frame(width: done ? 8 : 4, height: done ? 8 : 4)
        } else {
            Color.clear
        }
    }

    private var trainedCount: Int {
        guard let first = Self.months(until: today).first else { return 0 }
        return trained.filter { $0 >= first && $0 <= today }.count
    }

    /// "Dez"
    static func name(of month: LocalDate) -> String {
        month.date.formatted(.dateTime.month(.abbreviated)).replacingOccurrences(of: ".", with: "").capitalized
    }

    /// First days of this month and the two before it, oldest first.
    static func months(until today: LocalDate) -> [LocalDate] {
        (0..<3).reversed().compactMap { back in
            let index = today.year * 12 + today.month - 1 - back
            return LocalDate(year: index / 12, month: index % 12 + 1, day: 1)
        }
    }

    /// The month's days, after one empty cell per weekday before the 1st (weeks start on Monday).
    static func cells(of first: LocalDate) -> [LocalDate?] {
        var blanks = 0
        while first.weekStart.adding(days: blanks) < first { blanks += 1 }
        let days = (1...31).compactMap { LocalDate(year: first.year, month: first.month, day: $0) }
        return Array(repeating: nil, count: blanks) + days
    }
}
