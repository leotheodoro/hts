import HTSDesign
import SwiftUI

/// Round check of a habit or block: an outline, or a filled circle when done.
struct HabitCheckbox: View {
    let done: Bool

    var body: some View {
        Image(systemName: done ? "checkmark.circle.fill" : "circle").font(.system(size: HTSSpacing.space6))
            .foregroundStyle(done ? Color.hts.primary : Color.hts.lineStrong)
            .accessibilityHidden(true)
    }
}
