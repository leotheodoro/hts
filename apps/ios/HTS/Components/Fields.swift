import HTSDesign
import HTSDomain
import SwiftUI
import UIKit

/// Small label above a form control.
struct FieldLabel: View {
    let text: LocalizedStringKey

    var body: some View {
        Text(text).htsTextStyle(.label).foregroundStyle(Color.hts.secondary)
    }
}

/// Rounded text field on `surface-raised`, 52 pt tall for one-hand use.
struct HTSTextField: View {
    let label: LocalizedStringKey
    @Binding var text: String
    var prompt: LocalizedStringKey = ""
    /// Hides the text (password) and lets iOS offer saved passwords.
    var secure = false
    var contentType: UITextContentType?

    var body: some View {
        VStack(alignment: .leading, spacing: HTSSpacing.space2) {
            FieldLabel(text: label)
            Group {
                if secure {
                    SecureField(text: $text, prompt: Text(prompt).foregroundStyle(Color.hts.tertiary)) { Text(label) }
                } else {
                    TextField(text: $text, prompt: Text(prompt).foregroundStyle(Color.hts.tertiary)) { Text(label) }
                }
            }
            .textContentType(contentType)
            .htsTextStyle(.body)
            .foregroundStyle(Color.hts.primary)
            .padding(.horizontal, HTSSpacing.space4)
            .frame(minHeight: 52)
            .background(Color.hts.surfaceRaised, in: .hts(HTSRadius.md))
        }
    }
}

/// Capsule progress bar: `track` rail with a `primary` fill.
struct ProgressBar: View {
    let value: Double

    var body: some View {
        GeometryReader { proxy in
            ZStack(alignment: .leading) {
                Capsule().fill(Color.hts.track)
                Capsule().fill(Color.hts.primary)
                    .frame(width: proxy.size.width * min(max(value, 0), 1))
            }
        }
        .frame(height: HTSStroke.bar)
        .accessibilityElement()
        .accessibilityValue(Text(value, format: .percent.precision(.fractionLength(0))))
    }
}

/// Discreet chevron of a row or card that opens a page.
struct Chevron: View {
    var body: some View {
        Image(systemName: "chevron.right").font(.hts(.label)).foregroundStyle(Color.hts.tertiary)
            .accessibilityHidden(true)
    }
}

/// Hairline between the rows of a card.
struct RowDivider: View {
    var body: some View {
        Rectangle().fill(Color.hts.line).frame(height: HTSStroke.hair)
    }
}

/// A letter or symbol in a quiet circle, at the start of a row.
struct RowMark<Content: View>: View {
    @ViewBuilder let content: Content

    var body: some View {
        content.htsTextStyle(.bodyStrong).foregroundStyle(Color.hts.primary)
            .frame(width: 44, height: 44)
            .background(Color.hts.surfaceRaised, in: .circle)
    }
}

extension LocalDate {
    /// "02.11.26", as in the design system data samples.
    var short: String {
        String(format: "%02d.%02d.%02d", day, month, year % 100)
    }

    var date: Date {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = .current
        return calendar.date(from: DateComponents(year: year, month: month, day: day)) ?? .now
    }

    static var today: LocalDate { LocalDate(.now, in: .current) }
}
