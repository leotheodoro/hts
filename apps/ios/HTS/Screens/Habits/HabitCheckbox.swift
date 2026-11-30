import HTSDesign
import SwiftUI

/// Square box of a habit: empty on `line-strong`, filled `bone` with a check when done. Never `blood`: a habit is not
/// the main action nor a record.
struct HabitCheckbox: View {
    let done: Bool

    var body: some View {
        Rectangle()
            .fill(done ? Color.hts.bone : Color.clear)
            .overlay(Rectangle().strokeBorder(done ? Color.hts.bone : Color.hts.lineStrong, lineWidth: HTSStroke.hair))
            .overlay {
                if done {
                    Image(systemName: "checkmark").htsTextStyle(.dataSm).foregroundStyle(Color.hts.black)
                }
            }
            .frame(width: HTSSpacing.space5, height: HTSSpacing.space5)
            .accessibilityHidden(true)
    }
}
