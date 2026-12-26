import HTSDesign
import HTSDomain
import SwiftUI

/// The "Sistema" window of a level-up (docs/decisions/0048): it opens from a line of light, the old level gives way to
/// the new one, then come the new rank (if any), the attributes that gained XP and what is missing for the next rank.
/// The only screen of the app with glow. The sequence takes at most about 3.5 s. A tap jumps to the end; "Continuar" is the only way out. Reduce Motion shows
/// the end state at once.
struct LevelUpView: View {
    let levelUp: LevelUp
    let onContinue: () -> Void

    private enum Step: Int, Comparable {
        case closed, line, open, title, level, rank, attributes, next, done

        static func < (lhs: Step, rhs: Step) -> Bool { lhs.rawValue < rhs.rawValue }
    }

    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @AccessibilityFocusState private var continueFocused: Bool
    @State private var step = Step.closed
    /// Attribute rows on screen, and how many of them have their bar filled.
    @State private var revealed = 0
    @State private var filled = 0
    /// Opacity of the light behind the window: strong when the number lands, soft after.
    @State private var flash = 0.0
    @State private var skipped = false

    /// Blue, or the colour of the new rank once the rank is on screen.
    private var accent: Color {
        if let rank = levelUp.newRank, step >= .rank { rank.id.color } else { Color.hts.primary }
    }

    private var glow: Color { accent.opacity(HTSOpacity.glow) }
    private var shape: RoundedRectangle { .hts(HTSRadius.lg) }

    var body: some View {
        ZStack {
            Color.hts.background.ignoresSafeArea()
            EllipticalGradient(
                colors: [accent.opacity(flash), accent.opacity(0)], center: .center, startRadiusFraction: 0,
                endRadiusFraction: 0.6
            )
            .ignoresSafeArea()
            .allowsHitTesting(false)
            window.padding(.horizontal, HTSSpacing.space8)
        }
        .contentShape(Rectangle())
        .onTapGesture { finish() }
        .sensoryFeedback(.success, trigger: step >= .level)
        .task { await play() }
        .task {
            // After the cover is on screen: an announcement posted while it appears is lost.
            try? await Task.sleep(for: .milliseconds(600))
            if !Task.isCancelled { AccessibilityNotification.Announcement(levelUp.announcement).post() }
        }
        .preferredColorScheme(.dark)
    }

    private var window: some View {
        VStack(alignment: .leading, spacing: HTSSpacing.space4) {
            VStack(alignment: .leading, spacing: HTSSpacing.space1) {
                // Always blue: the colour of a rank stays on its mark, the border and the light.
                Text("Sistema").htsTextStyle(.label).foregroundStyle(Color.hts.primary)
                    .shadow(color: Color.hts.primary.opacity(HTSOpacity.glow), radius: HTSRadius.glowInner)
                Text(verbatim: levelUp.title).htsTextStyle(.uiSection)
            }
            .shown(step >= .title)
            levelRow
            if let rank = levelUp.newRank {
                HStack(spacing: HTSSpacing.space3) {
                    // The text beside it already says "Rank D".
                    RankBadge(rank: rank).accessibilityHidden(true)
                    Text(verbatim: rank.label).htsTextStyle(.uiSection)
                }
                .shown(step >= .rank)
            }
            if !levelUp.attributes.isEmpty {
                Rectangle().fill(Color.hts.line).frame(height: HTSStroke.hair).shown(step >= .attributes)
                ForEach(Array(levelUp.attributes.enumerated()), id: \.element) { index, gain in
                    attributeRow(gain, filled: index < filled).shown(index < revealed)
                }
            }
            if let line = levelUp.nextRankLine {
                Text(verbatim: line).htsTextStyle(.caption).foregroundStyle(Color.hts.secondary)
                    .shown(step >= .next)
            }
            HTSButton("Continuar", action: onContinue)
                .accessibilityFocused($continueFocused)
                .shown(step >= .done)
                .allowsHitTesting(step >= .done)
        }
        .foregroundStyle(Color.hts.text)
        .padding(HTSSpacing.space5)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Color.hts.window, in: shape)
        .overlay {
            // The light of the border spilling inside.
            shape.stroke(glow, lineWidth: HTSStroke.bar).blur(radius: HTSRadius.glowInner).clipShape(shape)
                .allowsHitTesting(false)
        }
        .overlay(shape.strokeBorder(accent, lineWidth: HTSStroke.hair))
        .shadow(color: glow, radius: HTSRadius.glow)
        .scaleEffect(x: step >= .line ? 1 : 0.6, y: step >= .open ? 1 : 0.02)
        .opacity(step >= .line ? 1 : 0)
    }

    /// "5 → 6": the old level small and dim, the new one big and lit.
    private var levelRow: some View {
        VStack(alignment: .leading, spacing: HTSSpacing.space1) {
            Text("Nível").htsTextStyle(.label).foregroundStyle(Color.hts.secondary)
            HStack(alignment: .firstTextBaseline, spacing: HTSSpacing.space3) {
                Text(verbatim: "\(levelUp.levelBefore)").htsTextStyle(.uiSection)
                    .foregroundStyle(Color.hts.secondary)
                Image(systemName: "arrow.right").font(.hts(.label)).foregroundStyle(Color.hts.secondary)
                Text(verbatim: "\(levelUp.level)").htsTextStyle(.uiMark)
                    .fixedSize()
                    .shadow(color: glow, radius: HTSRadius.glowInner)
                    .scaleEffect(step >= .level ? 1 : 0.4, anchor: .leading)
                    .opacity(step >= .level ? 1 : 0)
            }
            .monospacedDigit()
        }
        .shown(step >= .title)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(Text("Nível \(levelUp.level)"))
    }

    private func attributeRow(_ gain: LevelUp.AttributeGain, filled: Bool) -> some View {
        VStack(alignment: .leading, spacing: HTSSpacing.space1) {
            HStack(spacing: HTSSpacing.space2) {
                Text(gain.attribute.label).htsTextStyle(.caption)
                Spacer()
                Text(verbatim: "+\(gain.xp)").htsTextStyle(.dataSm).monospacedDigit()
            }
            ProgressBar(value: filled ? gain.fraction : 0)
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(Text("\(Text(gain.attribute.label)), mais \(gain.xp), nível \(gain.level)"))
    }

    // MARK: - Sequence

    /// From the line of light to the button.
    private func play() async {
        guard !reduceMotion else { return finish() }
        advance(.line, .easeOut(duration: 0.27))
        guard await pause(270) else { return }
        advance(.open, .easeOut(duration: 0.33))
        guard await pause(450) else { return }
        advance(.title, .easeOut(duration: 0.4))
        guard await pause(350) else { return }
        advance(.level, .spring(response: 0.45, dampingFraction: 0.55))
        withAnimation(.easeOut(duration: 0.3)) { flash = HTSOpacity.glow }
        guard await pause(300) else { return }
        withAnimation(.easeOut(duration: 0.8)) { flash = HTSOpacity.glowSoft }
        guard await pause(150) else { return }
        if levelUp.newRank != nil {
            advance(.rank, .easeOut(duration: 0.4))
            guard await pause(300) else { return }
        }
        advance(.attributes, .easeOut(duration: 0.3))
        // Five attributes (a jiu-jitsu class) take little more than two: the whole stage stays within 1.2 s.
        let each = min(400, 1200 / max(levelUp.attributes.count, 1))
        for _ in levelUp.attributes {
            withAnimation(.easeOut(duration: 0.3)) { revealed += 1 }
            withAnimation(.easeOut(duration: 0.7).delay(0.1)) { filled += 1 }
            guard await pause(each) else { return }
        }
        guard await pause(200) else { return }
        advance(.next, .easeOut(duration: 0.4))
        guard await pause(300) else { return }
        advance(.done, .easeOut(duration: 0.3))
        continueFocused = true
    }

    private func advance(_ next: Step, _ animation: Animation) {
        guard step < next else { return }
        withAnimation(animation) { step = next }
    }

    /// False when the view went away or a tap skipped the sequence.
    private func pause(_ milliseconds: Int) async -> Bool {
        try? await Task.sleep(for: .milliseconds(milliseconds))
        return !Task.isCancelled && !skipped
    }

    /// The end state: a tap jumps here, and Reduce Motion starts here.
    private func finish() {
        guard step < .done else { return }
        skipped = true
        let end = {
            step = .done
            revealed = levelUp.attributes.count
            filled = levelUp.attributes.count
            flash = HTSOpacity.glowSoft
        }
        if reduceMotion { end() } else { withAnimation(.easeOut(duration: 0.2), end) }
    }
}

extension View {
    /// A part of the window that fades up into its place; it always takes its room, so the window never resizes.
    fileprivate func shown(_ on: Bool) -> some View {
        opacity(on ? 1 : 0).offset(y: on ? 0 : HTSSpacing.space2).accessibilityHidden(!on)
    }
}
