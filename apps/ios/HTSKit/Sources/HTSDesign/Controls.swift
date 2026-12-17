import SwiftUI

/// Capsule segmented control: the selected segment in `primary`. 44 pt tall.
public struct HTSSegmented<Value: Hashable>: View {
    private let options: [(value: Value, label: LocalizedStringKey)]
    @Binding private var selection: Value

    public init(selection: Binding<Value>, options: [(value: Value, label: LocalizedStringKey)]) {
        _selection = selection
        self.options = options
    }

    public var body: some View {
        HStack(spacing: 0) {
            ForEach(Array(options.enumerated()), id: \.offset) { _, option in
                let selected = option.value == selection
                Button {
                    selection = option.value
                } label: {
                    Text(option.label)
                        .htsTextStyle(.bodyStrong)
                        .foregroundStyle(selected ? Color.hts.onPrimary : Color.hts.secondary)
                        .frame(maxWidth: .infinity, minHeight: 44)
                        .background(selected ? Color.hts.primary : Color.clear, in: .capsule)
                }
                .accessibilityAddTraits(selected ? .isSelected : [])
            }
        }
        .background(Color.hts.surfaceRaised, in: .capsule)
    }
}

/// Stepper: round −/+ buttons of 44 pt around the value in the `data` style.
public struct HTSStepper: View {
    private let label: LocalizedStringKey
    @Binding private var value: Int
    private let range: ClosedRange<Int>
    private let step: Int
    private let format: (Int) -> String

    public init(
        _ label: LocalizedStringKey, value: Binding<Int>, in range: ClosedRange<Int>, step: Int = 1,
        format: @escaping (Int) -> String = { String($0) }
    ) {
        self.label = label
        _value = value
        self.range = range
        self.step = step
        self.format = format
    }

    public var body: some View {
        HStack(spacing: HTSSpacing.space3) {
            Text(label).htsTextStyle(.body).foregroundStyle(Color.hts.primary)
            Spacer()
            button("minus", enabled: value - step >= range.lowerBound) { value -= step }
                .accessibilityLabel("Diminuir")
            Text(verbatim: format(value)).htsTextStyle(.data).foregroundStyle(Color.hts.primary)
                .frame(minWidth: 64)
                .accessibilityHidden(true)
            button("plus", enabled: value + step <= range.upperBound) { value += step }
                .accessibilityLabel("Aumentar")
        }
        .accessibilityElement(children: .contain)
        .accessibilityValue(Text(verbatim: format(value)))
    }

    private func button(_ symbol: String, enabled: Bool, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Image(systemName: symbol).frame(width: 44, height: 44)
                .background(Color.hts.surfaceRaised, in: .circle)
        }
        .foregroundStyle(enabled ? Color.hts.primary : Color.hts.tertiary)
        .disabled(!enabled)
    }
}

/// Date field: shows the day as "02.11.26" and opens an inline calendar below on tap.
public struct HTSDateField: View {
    private let label: LocalizedStringKey
    @Binding private var date: Date
    @State private var open = false

    public init(_ label: LocalizedStringKey, date: Binding<Date>) {
        self.label = label
        _date = date
    }

    public var body: some View {
        VStack(alignment: .leading, spacing: HTSSpacing.space2) {
            Button {
                open.toggle()
            } label: {
                HStack {
                    Text(label).htsTextStyle(.body).foregroundStyle(Color.hts.primary)
                    Spacer()
                    Text(verbatim: date.formatted(.dateTime.day(.twoDigits).month(.twoDigits).year(.twoDigits)))
                        .htsTextStyle(.data).foregroundStyle(Color.hts.primary)
                    Image(systemName: open ? "chevron.up" : "chevron.down")
                        .foregroundStyle(Color.hts.primary)
                }
                .frame(minHeight: 44)
            }
            if open {
                DatePicker("", selection: $date, displayedComponents: .date)
                    .datePickerStyle(.graphical)
                    .labelsHidden()
                    .tint(Color.hts.primary)
                    .padding(HTSSpacing.space2)
                    .background(Color.hts.surface, in: .hts(HTSRadius.lg))
            }
        }
    }
}
