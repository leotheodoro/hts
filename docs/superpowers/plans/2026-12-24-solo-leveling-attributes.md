# Solo Leveling Attributes Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Replace the seven attributes (FOR, EXP, GÁS, COR, MOB, DIS, TÉC) with five (FOR, AGI, PER, VIT, INT) derived from weighted sources.

**Architecture:** What a block stores today as "attribute" (`strength`, `power`, `conditioning`, `core`, `mobility`) keeps its stored values and names and becomes a `Stimulus` in code. The five new attributes are never stored: a weight table in `progression.json` turns stimuli, jiu-jitsu logs and habit cycles into attribute XP. No database migration, no API change.

**Tech Stack:** TypeScript + vitest (`packages/progression`), Swift 6 + Swift Testing + GRDB (`HTSKit`), SwiftUI + String Catalog (`HTS`), Astro (`apps/web`).

**Spec:** `docs/superpowers/specs/2026-12-24-solo-leveling-attributes-design.md`

## Global Constraints

- Attributes, in this order everywhere: `strength` FOR Força, `agility` AGI Agilidade, `perception` PER Percepção, `vitality` VIT Vitalidade, `intelligence` INT Inteligência.
- Stimulus raw values never change: `strength`, `power`, `conditioning`, `core`, `mobility`. Labels: Força, Potência, Cardio, Core, Mobilidade. A stimulus has no abbreviation.
- Weights per completed set: strength → FOR 10, VIT 6; core → FOR 10, VIT 6; conditioning → AGI 10, VIT 6; power → AGI 10, VIT 6; mobility → VIT 10, AGI 3.
- Several stimuli on one block or Garmin type: per attribute, the largest weight, never the sum.
- Jiu-jitsu per complete 30 min: PER 120, FOR 30, AGI 30, VIT 30, INT 30. Habit per 7-day cycle: VIT 70 (×2 from day 30). Athlete XP rules do not change (set 10, jiu 150, habit 15).
- Garmin: base = `round(minutes × 10 / 4)`, capped at 60 min; each attribute gets `floor((base × weight + 5) / 10)`.
- No migration, no change in `apps/api`, in `packages/contracts`, in `starter-plan.json`, in SQLite or Postgres column names, or in any stored or synced JSON key (`attributes`, `default_attribute`, `defaultAttribute`).
- Rules change in TS and Swift together with fixtures in `packages/fixtures`; never hand-edit the copies under `apps/ios/HTSKit`, run `pnpm sync:shared`.
- UI text in pt-BR in the String Catalog; tokens only; no emoji, exclamation mark or upper case.
- Commits: gitmoji + short imperative English, no AI co-author line. Node 24 for pnpm (`source ~/.nvm/nvm.sh && nvm use 24`). Branch `<issue>-solo-leveling-attributes`; PR body `Closes #<issue>`; the PR waits for the Leo to check on the iPhone before merge.

## Review Focus

1. A plan created before this change (stored `attributes: ["conditioning","core"]`, snapshots inside old sessions, the production coach plans) still decodes, syncs and gives XP. Pinned in Task 2 (round-trip tests on stored keys).
2. A block or Garmin type with two stimuli that land on the same attribute (strength + core, conditioning + power) gives that attribute once. Pinned in Task 1 fixtures.
3. An athlete with only habits or only jiu-jitsu (no sets) gets VIT or PER levels, and `asOf` 30 days ago excludes later cycles and logs. Pinned in Task 2.
4. A jiu-jitsu log on the same day as a workout does not show as a gain on "Treino concluído"; habit VIT is in both before and after. Pinned in Task 2.
5. Unknown Garmin type, zero-minute activity, uncompleted sets, empty stimuli list: all five attributes present with 0 XP and level 1, no crash. Pinned in Task 1 fixtures.

---

### Task 1: Rules and fixtures in TypeScript

**Files:**
- Modify: `packages/progression/progression.json`, `packages/progression/src/index.ts`, `packages/progression/test/fixtures.test.ts`
- Modify: `packages/fixtures/attribute-levels.json`, `activity-xp.json`, `jiu-jitsu-xp.json`, `habit-xp.json`

**Interfaces — Produces (TS):**

```ts
export const STIMULI = ["strength", "power", "conditioning", "core", "mobility"] as const;
export type Stimulus = (typeof STIMULI)[number];
export const ATTRIBUTES = ["strength", "agility", "perception", "vitality", "intelligence"] as const;
export type Attribute = (typeof ATTRIBUTES)[number];
/** Always the five keys; 0 when nothing. */
export type AttributeXp = Record<Attribute, number>;

// ProgressionRules additions and changes
attributes: { stimulus: Record<Stimulus, Partial<AttributeXp>> };
activity: { ...; stimuli: Record<string, Stimulus[]> };          // was `attributes`
habit: { ...; vitalityXp: number };                                // was `disciplineXp`
jiuJitsu: { blockMinutes; maxMinutes; athleteXp; attributes: Partial<AttributeXp> }; // no conditioningXp/techniqueXp

export function stimulusWeights(stimuli: Stimulus[], r?: ProgressionRules): AttributeXp; // max per attribute
export interface AttributeSet { stimuli: Stimulus[]; completed: boolean }
export function attributeLevels(sets: AttributeSet[], extra?: Partial<AttributeXp>[], r?: ProgressionRules)
  : Record<Attribute, { xp: number; level: number }>;
export interface ActivityXp { minutes: number; xp: number; attributes: AttributeXp }
export interface JiuJitsuXp { xp: number; attributes: AttributeXp }
export interface HabitCycle { habitId: string; localDate: string; vitalityXp: number; athleteXp: number }
export interface HabitXp { cycles: HabitCycle[]; vitalityXp: number; athleteXp: number }
```

`activity.attributeXp` and `activity.minutesPerAttributeXp` stay in the rules as the base rate.

- [ ] **Step 1: Rewrite the four fixtures (failing tests)**

`attribute-levels.json`: input `{ sets: [{ stimuli, completed }], extra?: [...] }`, expected the five attributes with `{ xp, level }`. Cases (omitted attributes are `{ xp: 0, level: 1 }`):

| Name | Input | Expected XP |
| --- | --- | --- |
| nothing done | no sets | all 0, level 1 |
| a strength set | 1 × `[strength]` | strength 10, vitality 6 |
| a core set counts as strength | 1 × `[core]` | strength 10, vitality 6 |
| a cardio set | 1 × `[conditioning]` | agility 10, vitality 6 |
| a power set | 1 × `[power]` | agility 10, vitality 6 |
| a mobility set | 1 × `[mobility]` | vitality 10, agility 3 |
| two stimuli on one attribute count once | 1 × `[strength, core]` | strength 10, vitality 6 |
| two stimuli on different attributes | 1 × `[conditioning, strength]` | agility 10, strength 10, vitality 6 |
| a repeated stimulus counts once | 1 × `[strength, strength]` | strength 10, vitality 6 |
| an open set gives nothing | 1 × `[strength]` not completed | all 0 |
| a block without stimuli gives nothing | 1 × `[]` | all 0 |
| eleven strength sets reach level 2 | 11 × `[strength]` | strength 110 (level 2), vitality 66 |
| jiu-jitsu and a habit cycle alone | no sets, extra `[{perception:120,strength:30,agility:30,vitality:30,intelligence:30},{vitality:70}]` | perception 120 (level 2), vitality 100, strength 30, agility 30, intelligence 30 |

`activity-xp.json`: expected `{ minutes, xp, attributes }` with the five keys. Cases: RUNNING 1200 s → 20 min, xp 100, agility 50, vitality 30; SWIMMING 1800 s → 30, xp 150, agility 75, strength 75, vitality 45; YOGA 600 s → 10, xp 50, vitality 25, agility 8; HIIT 1200 s → 20, xp 100, agility 50, vitality 30; STRENGTH_TRAINING 420 s → 7, xp 35, strength 18, vitality 11; RUNNING 5400 s → capped 60, xp 300, agility 150, vitality 90; unknown type 1200 s → 20, xp 100, all 0; RUNNING 0 s → 0, xp 0, all 0. Use the type keys that exist in `progression.json` (check the exact spelling of the strength and HIIT keys there).

`jiu-jitsu-xp.json`: expected `{ xp, attributes }`. Cases: 30 → 150, perception 120, the other four 30; 90 → 450, perception 360, others 90; 29 → 0, all 0; 200 → 900 (capped at 180), perception 720, others 180; 0 and negative → 0.

`habit-xp.json`: rename every `disciplineXp` to `vitalityXp`; values do not change.

In `fixtures.test.ts`: `attributeLevels(input.sets, input.extra)`; the other three blocks keep comparing with `toEqual`.

- [ ] **Step 2: Run to see them fail**

Run: `pnpm --filter progression test`
Expected: FAIL in `attributeLevels`, `activityXp`, `jiuJitsuXp`, `habitXp`.

- [ ] **Step 3: Change the rules**

`progression.json`: add `attributes.stimulus` with the Global Constraints weights and a `note` in pt-BR saying a set of stimuli takes the largest weight per attribute; rename `activity.attributes` to `activity.stimuli` (values untouched) and rewrite `activity.note` with the new names; `habit.disciplineXp` → `habit.vitalityXp` and fix its note; `jiuJitsu` loses `conditioningXp`/`techniqueXp`, gains `attributes`, note updated. Do not reformat the file (edit in place; `pnpm exec biome format --write` only if lint asks).

`index.ts`: apply the Interfaces block. `attributeLevels` adds `stimulusWeights(set.stimuli)` per completed set and every key of every `extra` entry. `activityXp` computes the base as today and applies `Math.floor((base * weight + 5) / 10)` over `stimulusWeights(a.stimuli[type] ?? [])`. `jiuJitsuXp` multiplies `r.jiuJitsu.attributes` by the blocks.

- [ ] **Step 4: Green**

Run: `pnpm --filter progression test && pnpm lint && pnpm typecheck`
Expected: PASS.

- [ ] **Step 5: Commit**

```bash
git add packages/progression packages/fixtures
git commit -m "✨ Derive five attributes from stimulus weights in the rules"
```

---

### Task 2: HTSKit (domain and persistence)

**Files:**
- Modify: `apps/ios/HTSKit/Sources/HTSDomain/Plan/Enums.swift`, `Plan/Plan.swift`, `Plan/TemplateDraft.swift`, `Record/PlanSnapshot.swift`, `AttributeLevels.swift`, `Activity.swift`, `JiuJitsu.swift`, `Habits.swift`, `Progression.swift`
- Modify: `apps/ios/HTSKit/Sources/HTSPersistence/ProgressService.swift`, `AppDatabase.swift`, `ExerciseCatalog.swift`, and any other file there that names `Attribute`, `.attributes` of a block or `defaultAttribute`
- Test: `apps/ios/HTSKit/Tests/HTSDomainTests/SharedFixtureTests.swift`, `Tests/HTSPersistenceTests/ProgressServiceTests.swift`, `ProgressServiceActivityTests.swift`, `ProgressServiceHabitTests.swift`, `JiuJitsuTests.swift`, `TemplateServiceTests.swift`, plus a new `StimulusCodingTests.swift` in `HTSPersistenceTests`
- Generated: run `pnpm --filter api contracts:generate && pnpm sync:shared` first

**Interfaces:**
- Consumes: Task 1's `progression.json` shape and fixtures.
- Produces (Swift):

```swift
public enum Stimulus: String, Codable, Sendable, CaseIterable { case strength, power, conditioning, core, mobility }
public enum Attribute: String, Codable, Sendable, CaseIterable, CodingKeyRepresentable {
    case strength, agility, perception, vitality, intelligence
}
// Stored names stay; Swift names change (CodingKeys / column mapping keep "attributes", "default_attribute").
WorkoutBlock.stimuli: [Stimulus]            // was attributes
Exercise.defaultStimulus: Stimulus?         // was defaultAttribute
TemplateDraft.Block.stimuli: [Stimulus]
PlanSnapshot block .stimuli: [Stimulus]     // JSON key stays "attributes"

ProgressionRules.attributes.stimulus: [Stimulus: [Attribute: Int]]
ProgressionRules.Activity.stimuli: [String: [Stimulus]]
ProgressionRules.Habit.vitalityXp: Int
ProgressionRules.JiuJitsu.attributes: [Attribute: Int]

public struct AttributeSet { public let stimuli: [Stimulus]; public let completed: Bool }
extension Progression {
    public func stimulusWeights(_ stimuli: [Stimulus]) -> [Attribute: Int]   // five keys, max per attribute
    public func attributeLevels(_ sets: [AttributeSet], extra: [[Attribute: Int]] = []) -> [Attribute: AttributeLevel]
}
public struct ActivityXP { public let minutes: Int; public let xp: Int; public let attributes: [Attribute: Int] }
public struct JiuJitsuXP { public let xp: Int; public let attributes: [Attribute: Int] }
HabitCycle.vitalityXP: Int; HabitXP.vitalityXP: Int

// ProgressService
public func attributeLevels(athleteId: UUID, asOf: Date? = nil) async throws -> [Attribute: AttributeLevel]
// sums sets, unlinked activities, jiu-jitsu logs and habit cycles; asOf cuts all four the way
// discipline(asOf:) and technique(asOf:) cut today
```

Deleted: `ActivityAttributeXP`, `ProgressService.discipline`, `ProgressService.technique`, `JiuJitsuXP.conditioningXP`/`techniqueXP`, `HabitCycle.disciplineXP`, `HabitXP.disciplineXP`. `Stimulus` needs `CodingKeyRepresentable` too, to decode `attributes.stimulus`.

- [ ] **Step 1: Sync, then update the fixture harness (failing)**

Run `pnpm --filter api contracts:generate && pnpm sync:shared`. In `SharedFixtureTests.swift` adapt the decodable inputs and outputs to Task 1's fixture shapes (`stimuli`, `extra`, `attributes` maps, `vitalityXp`). Compare attribute maps key by key over `Attribute.allCases`.

- [ ] **Step 2: Add the stored-key tests (failing)**

New `StimulusCodingTests.swift`:

```swift
/// A block saved before the rename keeps its column and its values.
@Test func aBlockRoundTripsThroughTheAttributesColumn() async throws {
    // insert a WorkoutBlock with stimuli [.conditioning, .core] through the repository the other tests use,
    // then read the raw row:
    let raw = try await database.writer.read { try String.fetchOne($0, sql: "SELECT attributes FROM block") }
    #expect(raw == #"["conditioning","core"]"#)
    // and fetch the block back
    #expect(fetched.stimuli == [.conditioning, .core])
}

/// An exercise keeps `default_attribute`.
@Test func anExerciseRoundTripsThroughDefaultAttribute() async throws {
    #expect(rawDefault == "mobility")
    #expect(fetched.defaultStimulus == .mobility)
}

/// A snapshot written by the old app (JSON key "attributes") still decodes.
@Test func anOldPlanSnapshotDecodes() throws {
    // decode a PlanSnapshot from literal JSON whose block has "attributes":["power"]
    #expect(snapshot.blocks.first?.stimuli == [.power])
    // and encoding it again writes "attributes", not "stimuli"
    #expect(String(data: try JSONEncoder().encode(snapshot), encoding: .utf8)?.contains(#""attributes""#) == true)
}
```

Fill the setup from the fixtures `PlanRepositoryTests` and `SessionRepositoryTests` already use; take the snapshot JSON shape from an existing snapshot test or from `PlanSnapshot`'s current encoding. Also assert, for the sync payload type that carries blocks (find it in `SyncService`), that an encoded block has the key `attributes` and an encoded exercise has `defaultAttribute`.

- [ ] **Step 3: Rewrite the service tests (failing)**

- `ProgressServiceTests` / `ProgressServiceActivityTests`: every assertion on `.conditioning`, `.power`, `.core`, `.mobility` as an attribute becomes the new attribute with the weighted value (e.g. a session of N strength sets: `levels[.strength]?.xp == 10 * N`, `levels[.vitality]?.xp == 6 * N`).
- `ProgressServiceHabitTests`: `discipline(...)` assertions become `attributeLevels(...)[.vitality]`; add `habitsAloneGiveVitality` (one closed cycle, no sessions → vitality 70, the other four 0) and `asOfLeavesLaterCyclesOut` (cycle closed after `asOf` → vitality 0).
- `JiuJitsuTests`: `technique(...)` and GÁS assertions become `attributeLevels`: 90 min → perception 360, strength 90, agility 90, vitality 90, intelligence 90; `techniqueAsOf` becomes `perceptionAsOf`. `completionKeepsJiuSilent`: `attributeGains` has no `.perception`, and `attributesBefore[.perception]?.xp == 360` equals after.
- Add `completionCountsHabitVitalityOnBothSides`: one closed habit cycle before a strength workout → `attributesBefore[.vitality]?.xp == 70`, `attributesAfter[.vitality]?.xp == 70 + 6 × sets`, and `attributeGains == [.strength, .vitality]`.
- `TemplateServiceTests` and the other persistence tests: rename `attributes:` / `defaultAttribute:` arguments to `stimuli:` / `defaultStimulus:`.

- [ ] **Step 4: Run to see them fail**

Run: `make ios-kit-test`
Expected: compile errors or failures in the tests above.

- [ ] **Step 5: Implement the domain**

Apply the Interfaces block. `Enums.swift`: the enum is renamed `Stimulus` (comment: raw values match the Postgres enum `attribute`). `AppDatabase.swift`: the historic migrations use `oneOf(Stimulus.self)`; the generated SQL must be byte-identical to before (same raw values, same order). Models keep their stored names through `CodingKeys` (and GRDB column names where the record defines them). `activityXP` rounds the base exactly as today, then applies the integer formula.

- [ ] **Step 6: Implement `ProgressService`**

`attributeLevels(athleteId:asOf:)` builds `extra` from unlinked activities (`ActivityXP.attributes`), jiu-jitsu logs (`jiuJitsuXP(minutes:).attributes`) and habit cycles (`[.vitality: cycle.vitalityXP]`), reusing the cut-off logic that `discipline` and `technique` have today, then deletes those two methods. `completion(sessionId:)` keeps its own cut-offs (jiu-jitsu by `createdAt < session.startedAt`) and adds the same habit cycles to before and after. `attributeGains` iterates `Attribute.allCases`.

- [ ] **Step 7: Green**

Run: `make ios-kit-test`
Expected: PASS, including `SchemaParityTests`. (The app target does not compile until Task 3.)

- [ ] **Step 8: Commit**

```bash
git add apps/ios/HTSKit packages
git commit -m "♻️ Rename block attributes to stimuli and compute the five attributes in HTSKit"
```

---

### Task 3: iOS app

**Files:**
- Modify: `apps/ios/HTS/Components/DomainLabels.swift`, `Components/AttributeBadges.swift`, `Screens/ProgressModel.swift`, `ProgressScreen.swift`, `ProfileScreen.swift`, `Screens/Templates/TemplateEditorSheet.swift`, `Screens/Session/SessionCompleteView.swift`, `Screens/JiuJitsu/JiuJitsuSheet.swift`, `Screens/Journal/JiuJitsuDetailSheet.swift`, `Screens/Journal/ActivityDetailSheet.swift`, `Screens/JournalScreen.swift`, `App/DemoData.swift`, the habit screens that name DIS, `Resources/Localizable.xcstrings`, and every other file the compiler flags
- Test: `apps/ios/HTSTests/ProgressModelTests.swift`, `RestTimerModelTests.swift`, and any other test the rename breaks

**Interfaces:**
- Consumes: Task 2's `Stimulus`, `Attribute`, `ProgressService.attributeLevels`, `ActivityXP.attributes`, `JiuJitsuXP.attributes`.
- Produces:
  - `extension Stimulus { var label: LocalizedStringKey }`: Força, Potência, Cardio, Core, Mobilidade.
  - `extension Attribute { var abbreviation: String; var label: LocalizedStringKey }`: FOR/AGI/PER/VIT/INT and Força/Agilidade/Percepção/Vitalidade/Inteligência.
  - `AttributeBadges(attributes: [Attribute])` (names, for Garmin rows) and `StimulusBadges(stimuli: [Stimulus])` (block headings); `BlockLabel(kind:minutes:stimuli:)`.
  - `ProgressModel.attributes`: five rows in `Attribute.allCases` order; `ExtraAttributeRow`, `discipline` and `technique` are deleted.

- [ ] **Step 1: Rewrite `ProgressModelTests` attribute tests (failing)**

`eachAttributeShowsItsChangeOverTheMonth` uses the new cases and asserts five rows in the order FOR, AGI, PER, VIT, INT, including an attribute absent from the input showing level 1 with no change (INT). Remove tests of the extra rows.

- [ ] **Step 2: Update models and components**

`ProgressModel.load` calls `attributeLevels` now and 30 days ago and builds the five rows; nothing else feeds the list. `DomainLabels`, `AttributeBadges`, `BlockLabel` per the Interfaces block (the rule "a stimulus with the block's own name is not repeated" stays).

- [ ] **Step 3: Update screens**

- Progresso and Perfil › Atributos: five rows; the "Disciplina" and "Técnica" rows and their state go.
- Template editor: section label "Estímulo"; chips show the full stimulus label and wrap to a second row when they do not fit one (use the wrapping layout the project already has if there is one; otherwise a `ViewThatFits` between one `HStack` and two rows). `AttributeChip` becomes `StimulusChip`.
- Treino concluído: the gains list uses `Attribute.abbreviation` and `label`.
- Jiu-jitsu sheet: the summary under the duration is `+<xp> XP` on one line and, below it, `PER +n · FOR +n · AGI +n · VIT +n · INT +n` from `xp.attributes`, in `Attribute.allCases` order, skipping zeros. Jiu-jitsu detail in the Diário: one row per non-zero attribute.
- Garmin detail: one row per non-zero attribute (`AGI +25`), and the "+N XP em cada um" text is removed. Diário row: `AttributeBadges` with the non-zero attributes in order.
- Habits: every user-facing "DIS" or "Disciplina" as the reward becomes "VIT" or "Vitalidade".

- [ ] **Step 4: String Catalog**

Add the new keys the catalog lists by hand (follow how existing attribute keys are stored); remove keys left unused (old attribute names, "Disciplina", "Técnica", "+… XP em cada um").

- [ ] **Step 5: Prove nothing is left**

Run: `grep -rnE "\bDIS\b|\bTÉC\b|\bEXP\b|GÁS|\bCOR\b|\bMOB\b|Disciplina|Técnica|Explosão|Resistência|disciplineXP|techniqueXP|conditioningXP|defaultAttribute|AttributeChip" apps/ios/HTS apps/ios/HTSTests apps/ios/HTSKit/Sources apps/ios/HTSKit/Tests`
Expected: only stored-name mappings (`CodingKeys` lines with `"attributes"` / `"default_attribute"` / `"defaultAttribute"`) and SQL column names.

- [ ] **Step 6: Tests and lint**

Run: `make ios-format && make ios-lint && make ios-test`
Expected: PASS.

- [ ] **Step 7: Look at it in the simulator**

Launch with `-HTSSeedDemo YES -HTSDemoActivities YES` and screenshot the Início. Then, with whatever navigation is available, check Progresso (five rows, INT at level 1), the template editor chips (no clipped word, at the simulator's default text size) and a Garmin detail. Record in the ledger which screens were actually seen.

- [ ] **Step 8: Commit**

```bash
git add apps/ios
git commit -m "💄 Show the five attributes and the stimulus picker in the app"
```

---

### Task 4: Site, ADR and docs

**Files:**
- Create: `docs/decisions/0046-solo-leveling-attributes.md`
- Modify: `docs/decisions/0039-habits.md`, `0040-jiu-jitsu.md` (one status note each), `docs/product/handoff-produto.md`, `docs/product/handoff-landing-page.md`, `docs/design/app-design-system.md`, `docs/design/design-system.md`, `CLAUDE.md`, `README.md`, `handoff.md`, `apps/web/src/i18n.ts`

- [ ] **Step 1: Site**

`i18n.ts`: `attributes.list` is `[["FOR","Força"],["AGI","Agilidade"],["PER","Percepção"],["VIT","Vitalidade"],["INT","Inteligência"]]` (en: Strength, Agility, Perception, Vitality, Intelligence); the attributes feature card says each kind of training feeds its attributes, naming the five (pt and en); any other mention of the old five follows.

Run: `pnpm --filter web build && pnpm lint && pnpm typecheck`
Expected: PASS, and `grep -rE "GÁS|Explosão|Resistência|\bMOB\b|\bCOR\b|\bEXP\b" apps/web/dist` prints nothing.

- [ ] **Step 2: ADR 0046**

Same format as 0045, pt-BR: context (ficha do Solo Leveling, depois da 0045), decision (Global Constraints of this plan, the stimulus vocabulary, no migration, the max-per-attribute rule with the força + core example, the Garmin formula), consequences (Vitalidade is the highest by far; Percepção only from jiu-jitsu; TÉC's 75 per 30 min is gone; levels are recomputed from history; column and enum names in the database still say "attribute" and renaming them is a separate decision). Add to 0039 and 0040 a line "DIS/TÉC substituídos pela 0046" under the status; 0023 stays as is.

- [ ] **Step 3: Product and design docs**

- `handoff-produto.md`: glossary rows for Atributos (the five) and Estímulo (what the block stores); the Bloco and Exercício rows say "estímulo"; the Atributos bullet states the weights table and that Inteligência has no source of its own yet; habits give VIT; jiu-jitsu gives PER 120 and 30 to the other four; screens table follows.
- `CLAUDE.md`: product bullet (attributes FOR, AGI, PER, VIT, INT, ADR 0046; habits give VIT; jiu-jitsu gives PER); glossary: `Atributo | Attribute: FOR=strength, AGI=agility, PER=perception, VIT=vitality, INT=intelligence (derivado, nunca gravado)` and a new row `Estímulo | Stimulus: strength, power, conditioning, core, mobility (gravado em block.attributes e exercise.default_attribute)`.
- The other files: replace the old attribute names where they describe the app today; `handoff.md` next ADR is 0047 and #241 also covers attribute screenshots.

- [ ] **Step 4: Prove nothing is left**

Run: `grep -rnE "\bDIS\b|\bTÉC\b|GÁS|Explosão|\bNÚC\b" --exclude-dir=node_modules --exclude-dir=.git --exclude-dir=dist --exclude-dir=.build --exclude-dir=.astro . | grep -vE "docs/superpowers/|docs/decisions/00(1|2|3|40|41)"`
Expected: no output (old ADRs and specs keep their history; 0039 and 0040 only in their own bodies).

- [ ] **Step 5: Full check and commit**

Run: `pnpm --filter api contracts:generate && pnpm sync:shared && pnpm test && pnpm lint && pnpm typecheck && git status --short`
Expected: PASS and no unexpected generated diff (the API tests need Docker Postgres on port 5442).

```bash
git add -A
git commit -m "📝 Record the five attributes in ADR 0046, the docs and the site"
```
