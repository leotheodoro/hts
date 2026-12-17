import HTSDesign
import HTSDomain
import SwiftUI
import UIKit

/// Fixed footer with the rest countdown, bar, −15 s, +15 s and Pular.
struct RestFooter: View {
    let model: ActiveSessionModel

    var body: some View {
        if let rest = model.rest {
            TimelineView(.periodic(from: .now, by: 0.25)) { context in
                VStack(spacing: HTSSpacing.space3) {
                    HStack(alignment: .center) {
                        VStack(alignment: .leading, spacing: HTSSpacing.space1) {
                            Text("Descanso").htsTextStyle(.label).foregroundStyle(Color.hts.secondary)
                            Text(verbatim: model.restExerciseName).htsTextStyle(.caption)
                                .foregroundStyle(Color.hts.secondary).lineLimit(1)
                        }
                        Spacer()
                        Text(verbatim: RestTimer.format(rest.remaining(at: context.date)))
                            .htsTextStyle(.uiDisplay).foregroundStyle(Color.hts.primary)
                            .accessibilityLabel("Descanso restante")
                    }
                    ProgressBar(value: rest.progress(at: context.date))
                    HStack(spacing: HTSSpacing.space2) {
                        footerButton("−15 s") { model.adjustRest(by: -RestTimer.step) }
                        footerButton("+15 s") { model.adjustRest(by: RestTimer.step) }
                        footerButton("Pular") { model.skipRest() }
                    }
                }
                .onChange(of: rest.isFinished(at: context.date)) { _, finished in
                    guard finished else { return }
                    UINotificationFeedbackGenerator().notificationOccurred(.success)
                    model.restDidFinish()
                }
            }
            .padding(HTSSpacing.space5)
            .background(Color.hts.surface, in: .hts(HTSRadius.lg))
            .padding(.horizontal, HTSSpacing.space3)
        }
    }

    private func footerButton(_ title: LocalizedStringKey, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Text(title).htsTextStyle(.bodyStrong).frame(maxWidth: .infinity, minHeight: 44)
                .background(Color.hts.surfaceRaised, in: .capsule)
        }
        .foregroundStyle(Color.hts.primary)
    }
}
