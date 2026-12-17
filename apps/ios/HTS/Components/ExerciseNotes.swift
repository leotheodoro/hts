import HTSDesign
import SwiftUI

/// Observações of a prescribed exercise (#212), under its prescription: the coach's words.
struct ExerciseNotes: View {
    let text: String

    var body: some View {
        Text(verbatim: text).htsTextStyle(.caption).foregroundStyle(Color.hts.primary)
            .fixedSize(horizontal: false, vertical: true)
            .accessibilityLabel(Text("Observações: \(text)"))
    }
}
