# Solo Leveling Ranks (E to S, no prestige) Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Replace the military ranks and the prestige lap with six letter ranks (E to S) and an uncapped athlete level; S is permanent.

**Architecture:** Pure removal. The rules (`progression.json`, TS, Swift) lose the four extra ranks, the rank `name` and the `prestige` block; level and rank come straight from total XP. The iOS app drops every prestige view and shows the rank as "Rank B". Nothing is stored (ADR 0010), so there is no migration and no API change.

**Tech Stack:** TypeScript + vitest (`packages/progression`), Swift 6 + Swift Testing (`HTSKit`, `HTS`), SwiftUI, String Catalog, Astro (`apps/web`).

**Spec:** `docs/superpowers/specs/2026-12-24-solo-leveling-ranks-design.md`

## Global Constraints

- Ranks and thresholds, exactly: E 1, D 5, C 10, B 15, A 22, S 30. Level curve (`base` 108, `exponent` 1.5) does not change.
- Athlete level has no cap and never restarts. No prestige, no stars, no rank above S.
- No rank names. The app shows "Rank <letter>"; "Patente" becomes "Rank" in every user-facing text (app, site, live docs).
- No leftover prestige code, asset, string or fixture field. No "disabled" config.
- No Solo Leveling art, character names or branding: letters only.
- Rule changes land in TS and Swift together, with fixtures (`packages/fixtures`); never edit the copies under `apps/ios/HTSKit` by hand, run `pnpm sync:shared`.
- UI text in pt-BR in `apps/ios/HTS/Resources/Localizable.xcstrings`; no literal colors, sizes or spacing; no emoji, no exclamation mark, no upper case.
- Commits: gitmoji + short imperative English message, no AI co-author line. Branch `<issue>-solo-leveling-ranks` from `main`; PR body has `Closes #<issue>` and `Closes #233` (obsolete: it asked the landing to list the military ranks and prestige).

## Review Focus

1. Total XP at or past the old lap (106384): level is 100 or more, rank S, XP bar fraction between 0 and 1. Pinned in Task 1 fixtures.
2. Progress ladder when the current rank is S: six steps, five `.reached` and one `.current`, no `.next`, no out-of-range index. Pinned in Task 2.
3. A session or jiu-jitsu log that raises the level while already S: `leveledUp` true, `rankedUp` false, no new-rank screen. Pinned in Tasks 1 and 2.
4. A session that crosses level 29 to 30: `rankedUp` true and the new-rank screen shows S. Pinned in Task 1.
5. Three-digit levels ("Rank S · nível 137", "424349 / 426912 XP") on the Home tile, Perfil line and Progresso header: no truncation. Manual check in Task 2, step 9.

---

### Task 1: Rules without prestige (TS, fixtures, HTSDomain, HTSPersistence)

**Files:**
- Modify: `packages/progression/progression.json`, `packages/progression/src/index.ts`, `packages/progression/test/fixtures.test.ts`
- Modify: `packages/fixtures/rank-for-level.json`, `packages/fixtures/athlete-level.json`, `packages/fixtures/progress-history.json`
- Modify: `apps/ios/HTSKit/Sources/HTSDomain/Progression.swift`, `.../HTSDomain/ProgressHistory.swift`, `apps/ios/HTSKit/Sources/HTSPersistence/ProgressService.swift`
- Test: `apps/ios/HTSKit/Tests/HTSDomainTests/SharedFixtureTests.swift`, `apps/ios/HTSKit/Tests/HTSPersistenceTests/JiuJitsuTests.swift`, `.../ProgressServiceTests.swift`
- Generated (do not hand-edit): everything `pnpm sync:shared` and `contracts:generate` rewrite

**Interfaces — Produces:**
- TS: `type RankId = "E" | "D" | "C" | "B" | "A" | "S"`; `interface Rank { id: RankId; minLevel: number }`; `athleteLevel(xp, r?): { level: number; rank: RankId }`; `ProgressHistory` without `prestige`. `cycleXp` and `ProgressionRules.prestige` are deleted.
- Swift: `enum RankID { e, d, c, b, a, s }`; `struct Rank { id: RankID; minLevel: Int }` (no `name`); `struct AthleteLevel { level: Int; rank: RankID }`; `Progression.athleteLevel(xp:) -> AthleteLevel`; `ProgressHistory { sessions, totalXp, level, rank }`. Deleted: `ProgressionRules.Prestige`, `ProgressionRules.prestige`, `Progression.cycleXp`, `Progression.AthleteProgress`, `Progression.athleteProgress(xp:)`, `ProgressHistory.prestige`, `Completion.prestiged`.
- `Completion.leveledUp` is `after.level > before.level`; `Completion.rankedUp` is `after.rank.id != before.rank.id`.

- [ ] **Step 1: Rewrite the three fixtures (failing tests)**

`rank-for-level.json`: `expected` is `{ "id": "<letter>" }` only. Cases (level → id): 1 E, 4 E, 5 D, 9 D, 10 C, 14 C, 15 B, 21 B, 22 A, 29 A, 30 S, 40 S, 99 S, 100 S, 250 S.

`athlete-level.json`: `expected` is `{ "level": n, "rank": "<letter>" }`. Cases (xp → level, rank): 0 → 1 E; 863 → 4 E; 864 → 5 D; 2916 → 10 C; 5657 → 15 B; 10393 → 22 A; 16865 → 29 A; 16866 → 30 S; 17746 → 31 S; 106383 → 99 S; 106384 → 100 S; 108000 → 101 S; 424349 → 250 S.

`progress-history.json`: remove `prestige` from every `expected`; for any case whose `totalXp` is 106384 or more, recompute `level` with the uncapped curve and set `rank` to `"S"`. Add a case `"XP past the old lap keeps counting"`: input `{ "sessions": [], "extraXp": 106384 }`, expected `{ "sessions": [], "totalXp": 106384, "level": 100, "rank": "S" }`.

In `fixtures.test.ts`, the `rankForLevel` block compares `{ id }` only. In `SharedFixtureTests.swift`, drop `name` from `RankOutput` and its assertion, and drop `prestige` from `HistoryOutput` and its assertion.

- [ ] **Step 2: Run to see them fail**

Run: `pnpm --filter progression test`
Expected: FAIL in `athleteLevel`, `rankForLevel` and `progressHistory` (prestige and S+ still present).

- [ ] **Step 3: Change the rules in TS**

`progression.json`: `ranks` is the six entries with `id` and `minLevel` only; delete the `prestige` block; in `level.note` replace "a patente S" with "o rank S". `index.ts`: apply the Interfaces block; `athleteLevel` is `levelForXp(xp)` plus `rankForLevel(level).id`; `progressHistory` keeps spreading `athleteLevel(totalXp)`.

- [ ] **Step 4: TS green, then regenerate shared files**

Run: `pnpm --filter progression test && pnpm typecheck && pnpm lint`
Expected: PASS.
Run: `pnpm --filter api contracts:generate && pnpm sync:shared`
Expected: `progression.json` and the three fixtures are copied into `apps/ios/HTSKit`; no diff in `packages/contracts`.

- [ ] **Step 5: Rewrite the HTSPersistence tests that describe a lap (failing)**

`JiuJitsuTests.completionThatCrossesALapIsPrestigeNotRankUp` becomes `completionPastLevelNinetyNineKeepsRankS`: same setup (the completion crosses 106384 XP); expect `before.level == 99`, `before.rank.id == .s`, `after.level == 100`, `after.rank.id == .s`, `leveledUp == true`, `rankedUp == false`.

Add to `ProgressServiceTests` a test `reachingLevelThirtyIsARankUpToS`: seed XP so the history sits just under 16866 (level 29, rank A) and complete a session that crosses it; expect `after.level == 30`, `after.rank.id == .s`, `rankedUp == true`. Use the seeding helpers the file already has (jiu-jitsu trainings give 150 XP per 30 min).

- [ ] **Step 6: Change HTSDomain and HTSPersistence**

Apply the Interfaces block. `Progression.history` builds `ProgressHistory(sessions:totalXp:level:rank:)` from `level(forXP: total)`. Remove every doc comment that cites ADR 0041 or a lap.

- [ ] **Step 7: Kit green**

Run: `make ios-kit-test`
Expected: PASS. (The app target does not compile until Task 2; that is expected.)

- [ ] **Step 8: Commit**

```bash
git add packages apps/ios/HTSKit
git commit -m "♻️ Drop prestige and military ranks from the progression rules"
```

---

### Task 2: iOS app shows "Rank <letter>" and no prestige

**Files:**
- Delete: `apps/ios/HTS/Components/PrestigeStars.swift`, `apps/ios/HTSTests/PrestigeStarsTests.swift`, `apps/ios/HTS/Resources/Assets.xcassets/rank-hero.imageset/`
- Modify: `apps/ios/HTS/Components/RankBadge.swift`, `apps/ios/HTS/Screens/HomeModel.swift`, `HomeScreen.swift`, `ProgressModel.swift`, `ProgressScreen.swift`, `ProfileScreen.swift`, `Session/SessionCompleteView.swift`, `JiuJitsu/JiuJitsuSheet.swift`, `apps/ios/HTS/Resources/Localizable.xcstrings`
- Test: `apps/ios/HTSTests/ProgressModelTests.swift`, `HomeModelTests.swift`, `RankBadgeTests.swift`

**Interfaces:**
- Consumes: Task 1's `Rank { id, minLevel }`, `ProgressHistory { totalXp, level, rank }`, `Progression.levelProgress(xp:)`, `Completion.rankedUp`.
- Produces: `extension Rank { var label: String }` in `RankBadge.swift`, returning `String(localized: "Rank \(id.rawValue)")` (catalog key `Rank %@`). `struct JiuJitsuLevelUp { let level: Int; let rank: Rank? }` (no `prestige`). `HomeModel.levelProgress` returns `Progression().levelProgress(xp: history.totalXp)`. The `ProgressHistory.lapXp` and `lapProgress` extensions are deleted; call sites use `totalXp`.

- [ ] **Step 1: Rewrite `ProgressModelTests` ladder tests (failing)**

Keep `theLadderMarksTheCurrentAndTheNextRank` (412 XP) with `[.e, .d, .c, .b, .a, .s]` and states `[.current, .next(xpMissing: 452), .locked, .locked, .locked, .locked]`. Replace the other three ladder tests with:

```swift
/// 10 XP before level 30: A is current and S is next.
@Test func justBeforeLevelThirtySIsNext() {
    let ladder = ProgressModel.ladder(totalXp: 16_856)
    #expect(ladder.map(\.state) == [.reached, .reached, .reached, .reached, .current, .next(xpMissing: 10)])
}

/// S is the top for good: at level 30, at the old lap (106384 XP) and far past it.
@Test(arguments: [16_866, 106_384, 424_349])
func onceSEveryOtherRankIsReached(totalXp: Int) {
    let ladder = ProgressModel.ladder(totalXp: totalXp)
    #expect(ladder.map(\.state) == [.reached, .reached, .reached, .reached, .reached, .current])
}
```

- [ ] **Step 2: Rewrite the `HomeModelTests` lap test (failing)**

`recordingJiuJitsuThatCrossesALapReturnsThePrestige` becomes `recordingJiuJitsuPastLevelNinetyNineIsOnlyALevelUp`: same seed (106300 XP before, 106450 after); expect `levelUp?.level == 100`, `levelUp?.rank == nil`, `model.history?.totalXp == 106_450`, `model.history?.rank.id == .s`.

- [ ] **Step 3: Update models**

`ProgressModel.ladder(totalXp:progression:)`: current rank is `progression.rank(forLevel: progression.level(forXP: totalXp))`; `xpMissing` is `xpToComplete(level: rank.minLevel - 1) - totalXp`. `HomeModel.recordJiuJitsu`: return nil unless `after.level > before.level`; otherwise `JiuJitsuLevelUp(level: after.level, rank: after.rank == before.rank ? nil : after.rank)`.

- [ ] **Step 4: Update views**

- `RankBadge` and `RankMark`: letter only, no `.hero` branch. Accessibility label is `rank.label`.
- Every `PrestigeStars(...)` call and every `prestige` branch goes (Home tile and card, Perfil, Progresso header, `RankUpView`, `JiuJitsuSheet`).
- Every `rank.name` becomes `rank.label`: Home tile title and card, Perfil line (`@username · Rank B · nível 17`), Progresso header (`Rank B · nível 17`), ladder row, jiu-jitsu sheet.
- `RankUpView(rank:level:onContinue)` loses `prestige`: caption "Novo rank", the big letter, and the level line it already shows. The line that printed the rank name is removed (the letter already says it).
- Progresso: section title "Patentes" becomes "Ranks"; the top step is `step.rank.id == .s`.
- XP readouts that used `lapXp` or `% cycleXp` print `totalXp` (Home, Progresso, `SessionCompleteView` animated bar). In `SessionCompleteView`, `shown` is `Progression().levelProgress(xp:)` and `newLevel` is `level.level > completion.before.level`; `showsRankUp` starts as `completion.rankedUp`.

- [ ] **Step 5: Update the String Catalog**

Add `Rank %@`, `Novo rank`, `Ranks`. Remove `PRESTÍGIO`, `Prestígio %lld`, `Patente %@`, `Nova patente`, `Patentes` and any other key left unused after Step 4.

- [ ] **Step 6: Fix comments and `RankBadgeTests`**

`RankBadgeTests.theLetterIsCentered` keeps running over `ProgressionRules.bundled.ranks` (now six); drop the skull from its comment. Remove comments that mention prestige, a lap, Herói de Guerra or military names in the files above.

- [ ] **Step 7: Prove nothing is left**

Run: `grep -rniE "prestig|lapXp|cycleXp|rank-hero|\.hero|patente|recruta|soldado|sargento|tenente|comandante|coronel|general|herói" apps/ios/HTS apps/ios/HTSTests apps/ios/HTSKit/Sources apps/ios/HTSKit/Tests`
Expected: no output.

- [ ] **Step 8: Tests and lint**

Run: `make ios-format && make ios-lint && make ios-test`
Expected: PASS.

- [ ] **Step 9: Look at it in the simulator**

Run the app (iOS 26.5 simulator). Check Início, Perfil, Progresso (six steps, top is S) and a completed workout. Then check three-digit levels: in `HomeModelTests`-style seeding or a debug launch with enough jiu-jitsu logs to pass 106384 XP, confirm "Rank S · nível 100" and the XP line fit without truncation on Início, Perfil and Progresso.

- [ ] **Step 10: Commit**

```bash
git add apps/ios
git commit -m "💄 Show letter ranks and remove prestige from the app"
```

---

### Task 3: Site, ADR and docs

**Files:**
- Create: `docs/decisions/0045-letter-ranks.md`
- Modify: `docs/decisions/0041-prestige.md` (status line only), `docs/decisions/README.md`, `docs/product/handoff-produto.md`, `docs/product/handoff-landing-page.md`, `docs/design/app-design-system.md`, `docs/design/design-system.md`, `CLAUDE.md`, `README.md`, `handoff.md`, `packages/design-tokens/app-tokens.json`, `packages/design-tokens/tokens.json` (the `usage` texts only)
- Modify: `apps/web/src/i18n.ts`, `apps/web/src/components/Landing.astro`

- [ ] **Step 1: Site**

`i18n.ts` (pt and en): `ranks.label` is "Ranks" in both; `ranks.list` is removed; the feature card title is "Ranks" and its body ends "o nível sobe o seu rank: de E a S." / "your level raises your rank: from E to S."; every "patente" in alt texts and descriptions becomes "rank". `Landing.astro`: the list renders `rankIds` alone (letters, no names).

Run: `pnpm --filter web build && pnpm lint && pnpm typecheck`
Expected: PASS; the built landing shows E D C B A S with no military word (`grep -riE "recruta|recruit|commander|comandante|patente" apps/web/dist` prints nothing).

- [ ] **Step 2: ADR 0045**

Same format as 0041 (`Data · Status: aceita · Substitui 0041`), in pt-BR, with: context (the Leo wants the Solo Leveling structure and S as the permanent top), decision (the Global Constraints of this plan; `athleteLevel(xp) = { level: levelForXp(xp), rank: rankForLevel(level) }`; no prestige), consequences (S arrives around 8 months and nothing new comes after it, by choice, "por enquanto"; an athlete who had prestige now sees level 100 or more and rank S). Set 0041's status to "substituída pela 0045" and update the index in `docs/decisions/README.md`.

- [ ] **Step 3: Product and design docs**

- `handoff-produto.md`: glossary row "Patente" becomes "Rank: de E a S; S é permanente e o nível segue subindo"; the "Patentes" bullet lists E (1 a 4), D (5 a 9), C (10 a 14), B (15 a 21), A (22 a 29), S (30 em diante); the "Prestígio" bullet is removed; other "patente" mentions become "rank".
- `CLAUDE.md`: product bullet says "rank (E a S; S é permanente, o nível não tem teto, ADR 0045)"; glossary row is `Rank | Rank`.
- `app-design-system.md`, `README.md`, `handoff.md`, `handoff-landing-page.md`, token `usage` texts: "patente" becomes "rank"; remove prestige and military names. `handoff.md`: next ADR is 0045 and #233 is no longer open.
- `docs/design/design-system.md` (brand): the scale line lists E, D, C, B, A, S without names; the prestige line is removed. Leave the shield and chevron visual language as is: whether the brand keeps it is a separate decision for the Leo (say so in the PR body).

After the token edits run `pnpm sync:shared`; expected: no change in `Tokens.swift` beyond comments, if any.

- [ ] **Step 4: Prove nothing is left**

Run: `grep -rniE "prestíg|prestige|recruta|herói de guerra|patente" --exclude-dir=node_modules --exclude-dir=.git --exclude-dir=dist --exclude-dir=.build . | grep -vE "docs/superpowers/|docs/decisions/00(10|19|23|33|39|40|41)"`
Expected: no output (old ADRs and old specs keep their history).

- [ ] **Step 5: Full check and commit**

Run: `pnpm test && pnpm lint && pnpm typecheck && git status --short`
Expected: PASS, and no uncommitted generated file after `pnpm --filter api contracts:generate && pnpm sync:shared`.

```bash
git add -A
git commit -m "📝 Record letter ranks in ADR 0045, the docs and the site"
```
