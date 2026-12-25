# Level-Up System Window Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Every level-up from a workout, a jiu-jitsu log or a habit mark opens one animated "Sistema" window that shows the old and new level, the new rank if any, the attributes that gained XP and what is missing for the next rank.

**Architecture:** A pure `LevelUp` value built from two progress pictures (before, after); a `LevelUpTracker` that takes those pictures around a write; one SwiftUI `LevelUpView` presented by the workout completion screen, the Home and the habit page. Nothing is stored.

**Tech Stack:** SwiftUI (iOS app target `HTS`), `HTSPersistence.ProgressService`, design tokens (`packages/design-tokens/app-tokens.json`), Swift Testing.

**Spec:** `docs/superpowers/specs/2026-12-25-level-up-system-window-design.md` (approved mockup: `docs/superpowers/specs/2026-12-25-level-up-mockup.html`, column B)

## Global Constraints

- Branch `251-level-up-window` from `249-blue-identity` (it needs `Color.hts.text`, `RankID.color`, `RankBadge` colours); rebase on `main` once PR #250 merges.
- The window shows only when `after.level > before.level`. Unmarking a habit never shows it. Garmin imports and sync never show it.
- UI text pt-BR in the String Catalog, no uppercase, no exclamation, no emoji: "Sistema", "Você subiu de nível", "Você subiu de rank", "Faltam %@ XP para o %@", "Continuar".
- Glow is allowed only inside `LevelUpView`, through tokens; no literal colour, radius or opacity in Swift.
- Reduce Motion: the final state at once, no movement; the haptic stays. Tapping anywhere jumps to the final state. "Continuar" is the only way out.
- Total sequence about 3.5 s.
- Gitmoji commits in English, no AI co-author line. PR stays draft until Leo checks on the iPhone.

## Review Focus

1. The window showing twice for one level-up: a workout finished right after a habit or jiu-jitsu log that already showed it (the completion's before/after both include earlier logs), or `fullScreenCover` re-presenting on a data reload.
2. A failed read around a successful write: the write must still count as saved and the window is simply skipped. Pinned in Task 2.
3. Multi-level jump (5 → 7) and a rank change in the same event: one window, final level, new rank. Pinned in Task 1.
4. Rank S: no "Faltam…" line, no crash. Pinned in Task 1.
5. Glow leaking: any `shadow` or blur outside `LevelUpView`; `ActiveSessionBar`'s system glass is pre-existing and out of scope.

---

### Task 1: `LevelUp` value

**Files:**
- Create: `apps/ios/HTS/Screens/LevelUp/LevelUp.swift`
- Test: `apps/ios/HTSTests/LevelUpTests.swift`

**Interfaces:**
- Produces:
  ```swift
  struct LevelUp: Hashable, Identifiable {
      struct AttributeGain: Hashable { let attribute: Attribute; let xp: Int; let level: Int; let fraction: Double }
      struct NextRank: Hashable { let rank: Rank; let xpMissing: Int }
      let id: UUID            // fresh per value, so the same level-up can present again
      let levelBefore: Int
      let level: Int
      let newRank: Rank?
      let attributes: [AttributeGain]
      let nextRank: NextRank?
      init?(before: ProgressHistory, after: ProgressHistory,
            attributesBefore: [Attribute: AttributeLevel], attributesAfter: [Attribute: AttributeLevel],
            progression: Progression = Progression())
  }
  ```
  (`NextRank` is a struct, not the tuple of the spec, so the value stays `Hashable`.)

- [ ] **Step 1: Write the failing tests** (`LevelUpTests`), building `ProgressHistory` with `Progression().history([], extraXP: n)`:
  - `noLevelUpIsNil`: same level before and after → `nil`; lower level after → `nil`.
  - `simpleLevelUp`: XP just below and just above `xpToComplete(level: 1)` → `levelBefore 1`, `level 2`, `newRank nil`.
  - `jumpOfTwoLevels`: `levelBefore 1`, `level 3`.
  - `newRankOnlyWhenItChanges`: crossing level 5 → `newRank?.id == .d`; a level-up inside rank D → `nil`.
  - `attributesOnlyWithGainInOrder`: before `[.vitality: 100 xp]`, after `[.vitality: 170, .strength: 30, .agility: 0]` → gains `[strength +30, vitality +70]` in that order, each with the after level and `Progression().levelProgress(xp:).fraction`.
  - `nextRank`: at rank D, `nextRank.rank.id == .c` and `xpMissing == xpToComplete(level: 9) - after.totalXp`; at rank S (XP ≥ `xpToComplete(level: 29)`) → `nil`.
- [ ] **Step 2:** Run `make ios-app-test`. Expected: FAIL to compile (`LevelUp` missing).
- [ ] **Step 3:** Implement `LevelUp`. Next rank = the first rank in `progression.rules.ranks` after `after.rank`; `xpMissing = max(xpToComplete(level: minLevel - 1) - after.totalXp, 0)` (same rule as `ProgressModel.ladder`).
- [ ] **Step 4:** Run `make ios-app-test`. Expected: PASS.
- [ ] **Step 5:** Commit `✨ Add the level-up value built from two progress pictures`.

### Task 2: Tracker and the three sources

**Files:**
- Create: `apps/ios/HTS/Screens/LevelUp/LevelUpTracker.swift`
- Modify: `apps/ios/HTS/Screens/HomeModel.swift`, `apps/ios/HTS/Screens/Habits/HabitDetailScreen.swift`, `apps/ios/HTS/Screens/JiuJitsu/JiuJitsuSheet.swift`
- Test: `apps/ios/HTSTests/LevelUpTrackerTests.swift`, `apps/ios/HTSTests/HomeModelTests.swift`

**Interfaces:**
- Consumes: `LevelUp.init?(before:after:attributesBefore:attributesAfter:)`.
- Produces:
  ```swift
  struct LevelUpTracker {
      init(database: AppDatabase, athleteId: UUID)
      /// Runs `write` between two reads of the progress. Rethrows what `write` throws. A failed read gives nil.
      func around(_ write: () async throws -> Void) async rethrows -> LevelUp?
  }
  extension LevelUp { init?(completion: ProgressService.Completion) }
  ```
  `HomeModel.toggle(_:today:) -> Bool` keeps its result and publishes `private(set) var levelUp: LevelUp?` only when the toggle marked (not unmarked) and the level rose; `HomeModel.recordJiuJitsu(...) -> LevelUp?` replaces `JiuJitsuLevelUp` (deleted) and also sets `levelUp`; `func clearLevelUp()`.

- [ ] **Step 1: Write the failing tests**
  - `LevelUpTrackerTests` (in-memory `AppDatabase`, local athlete): a write that logs 180 min of jiu-jitsu (900 XP) from zero → `level > 1`, `attributes` contains `.perception`; a write that changes nothing → `nil`; a write that throws → the error propagates.
  - `HomeModelTests`: `markingAHabitThatClosesACycleLevelsUp` (six earlier consecutive days checked directly in the repository, plus enough jiu-jitsu XP to sit 15 XP or less below a level end; `toggle` today → `model.levelUp?.attributes.first?.attribute == .vitality`); `markingWithoutLevelUpPublishesNothing`; `unmarkingPublishesNothing`; `recordJiuJitsuReturnsALevelUpWithPerception`; `clearLevelUp` sets it to nil.
  - `LevelUpTrackerTests.markingYesterdayOnTheHabitPage`: the same tracker around `HabitRepository.setDone(on: yesterday)` closing a cycle → non-nil (this is the call `HabitDetailScreen` makes).
  - `completionLevelUp`: `LevelUp(completion:)` is nil when `completion.leveledUp` is false and has `newRank` when `rankedUp` (build the completion with `ProgressService` as `ProgressModelTests` does).
- [ ] **Step 2:** Run `make ios-app-test`. Expected: FAIL to compile.
- [ ] **Step 3:** Implement `LevelUpTracker` (reads `ProgressService.history(...).history` and `attributeLevels(athleteId:)` before and after) and `LevelUp(completion:)`.
- [ ] **Step 4:** Wire the sources: `HomeModel.toggle` and `recordJiuJitsu` go through the tracker; `HabitDetailScreen.set` goes through a tracker and keeps a `@State var levelUp: LevelUp?` set only when `done` is true; `JiuJitsuSheet.save` always dismisses on success (its `levelUpView` and `levelUp` state are removed).
- [ ] **Step 5:** Run `make ios-app-test`. Expected: PASS.
- [ ] **Step 6:** Commit `✨ Detect level-ups around habit marks, jiu-jitsu logs and workouts`.

### Task 3: The window

**Files:**
- Create: `apps/ios/HTS/Screens/LevelUp/LevelUpView.swift`
- Modify: `packages/design-tokens/app-tokens.json` (+ `pnpm sync:shared`), `apps/ios/HTS/Screens/Session/SessionCompleteView.swift`, `apps/ios/HTS/Screens/HomeScreen.swift`, `apps/ios/HTS/Screens/Habits/HabitDetailScreen.swift`, `apps/ios/HTS/Navigation/RootView.swift` (debug argument), `apps/ios/HTS/Resources/Localizable.xcstrings`, `README.md` (launch arguments)
- Test: `apps/ios/HTSTests/LevelUpTests.swift` (text helpers)

**Interfaces:**
- Consumes: `LevelUp`.
- Produces: `struct LevelUpView: View { init(levelUp: LevelUp, onContinue: @escaping () -> Void) }`; `extension LevelUp { var title: String; var announcement: String; var nextRankLine: String? }`; `LevelUp.demo(rank: Bool)` under `#if DEBUG`.

- [ ] **Step 1: Write the failing tests:** `title` is "Você subiu de nível" without a new rank and "Você subiu de rank" with one; `announcement` is "Você subiu de nível. Nível 6." and, with a rank, ends with "Rank D."; `nextRankLine` is "Faltam 1.576 XP para o Rank C" for `xpMissing 1576` (pt-BR grouping) and nil at S.
- [ ] **Step 2:** Run `make ios-app-test`. Expected: FAIL.
- [ ] **Step 3:** Tokens: add `glow-radius` (spacing or a new `effect` group, whichever the generator already supports) and `opacity-glow`, `opacity-glow-inner`, with usage texts saying "só na janela de nível (ADR 0048)"; add a surface colour for the window if `surface` does not read as the mockup's dark blue (`window` `#101826`). Run `pnpm sync:shared`.
- [ ] **Step 4:** Implement `LevelUpView` following the mockup's column B and the spec's sequence: steps driven by one `Task` with sleeps (as `XPProgressCard.play` does), each step revealing with `withAnimation`; the opening is a scale from a thin horizontal line; the new level uses a spring; `UINotificationFeedbackGenerator().notificationOccurred(.success)` when the number lands; accent = `levelUp.newRank?.id.color ?? Color.hts.primary`, used for border, glow and the "Sistema" label; with a new rank, a row with `RankBadge` and the rank label after the number; attribute rows with `ProgressBar`; `HTSButton("Continuar")` last. `.onTapGesture` on the background jumps to the final state. Reduce Motion: final state from the start. `AccessibilityNotification.Announcement(levelUp.announcement).post()` on appear; each attribute row is one element ("Força, mais 70, nível 3").
- [ ] **Step 5:** Present it: `SessionCompleteView` shows `LevelUpView` first when `LevelUp(completion:)` is non-nil (`RankUpView` and `RankMark` are deleted); `HomeScreen` and `HabitDetailScreen` use `.fullScreenCover(item:)` bound to their `levelUp`, clearing it on continue. Debug: `-HTSDemoLevelUp YES` / `-HTSDemoLevelUp rank` presents `LevelUp.demo` over the Home; document it in `README.md`.
- [ ] **Step 6:** Run `make ios-format && make ios-lint && make ios-test`. Expected: PASS.
- [ ] **Step 7:** Screenshots on the simulator of both demo variants (after the sequence ends) and of a real workout completion that levels up (`-HTSStartDemoWorkout YES -HTSShowActiveSession YES -HTSDemoFinish YES`); read them against the mockup.
- [ ] **Step 8:** Commit `✨ Show the System window on every level-up`.

### Task 4: Docs

**Files:**
- Create: `docs/decisions/0048-level-up-window.md`
- Modify: `docs/decisions/0039-habits.md`, `0040-jiu-jitsu.md`, `0045-letter-ranks.md` (one note each), `docs/product/handoff-produto.md`, `docs/design/app-design-system.md`, `CLAUDE.md`, `handoff.md`

- [ ] **Step 1:** ADR 0048 in pt-BR, format of 0047: context, decision (the table of sources, one shared window, the sequence, glow only here through tokens, Reduce Motion and VoiceOver, no stored state, re-marking shows again), consequences (habit level-ups are no longer silent; "Novo rank" screen is gone; Garmin stays silent; a workout that crosses midnight may repeat a window). Notes in 0039, 0040, 0045. `app-design-system.md` and `CLAUDE.md`: "Sem sombra, gradiente ou glow, exceto a janela de nível (ADR 0048)". `handoff-produto.md`: habits, jiu-jitsu and "Treino concluído" texts. `handoff.md`: next ADR 0049.
- [ ] **Step 2:** Run `pnpm --filter api contracts:generate && pnpm sync:shared && pnpm test && pnpm lint && pnpm typecheck && git status --short`. Expected: PASS, no generated diff.
- [ ] **Step 3:** Commit `📝 Record the level-up window in ADR 0048 and the docs`.
