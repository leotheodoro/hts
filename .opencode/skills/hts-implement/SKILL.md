---
name: hts-implement
description: >
  Full-cycle feature implementation for the HTS (Hard To Submit) project.
  Use whenever the user asks to implement a feature, ticket, or change end-to-end
  in the HTS codebase — from scoping through code, review, tests, merge, and
  device install. Triggers on: /hts-implement, "implement this feature",
  "implement ticket #N", "build this end-to-end", or any request to take an HTS
  feature from idea to merged code on main. Do NOT use for quick fixes, one-file
  edits, questions, or partial tasks — only for full feature pipelines.
---

# hts-implement — Full-cycle HTS Feature Pipeline

This skill orchestrates a multi-agent loop that takes a feature from idea to
installed-on-iPhone. The user answers scoping questions once; after that,
the pipeline runs autonomously until the feature is merged and ready.

## Pipeline Overview

```
┌─────────────┐    ┌──────────────────┐    ┌────────────────┐    ┌──────────────┐    ┌───────────────┐
│  1. SCOPING  │───▶│ 2. PLANNING      │───▶│ 3. CODING      │───▶│ 4. REVIEW    │───▶│ 5. FINALIZE   │
│  (this agent)│    │  (subagent/opus) │    │  (subagent)    │    │  (subagent)  │    │  (this agent) │
│              │    │                  │    │                │    │  up to 3x    │    │               │
│  Ask user    │    │  Read ticket,    │    │  Implement per │    │  Code review │    │  Lint, test,  │
│  questions,  │    │  AGENTS.md,      │    │  plan. Commit  │    │  → feedback  │    │  merge, build │
│  close scope │    │  design system.  │    │  as it goes.   │    │  → fix loop  │    │  for device   │
└─────────────┘    │  Write plan.     │    └────────────────┘    └──────────────┘    └───────────────┘
                   └──────────────────┘
```

## How to Run This Pipeline

When the user invokes `/hts-implement`, follow these phases strictly and in
order. Do NOT skip phases. Each phase gates the next.

---

### Phase 1: Scoping (this agent — interactive)

Goal: understand what the user wants and close the scope before any code runs.

1. **If the user gave a GitHub issue number**, read it:
   ```
   gh issue view <N> --comments
   ```
   Extract: title, description, acceptance criteria, labels, and any discussion.

2. **If no issue**, ask the user what they want to build.

3. **Ask clarifying questions** to close the scope. Focus on:
   - What exactly should happen from the user's perspective (behavior)?
   - Which areas of the app are affected (iOS, API, both, packages)?
   - Any visual/design requirements? (reference `docs/design/app-design-system.md`)
   - Edge cases or constraints the user cares about.
   - Is there a related ADR or prior discussion?

4. **Summarize the scope** back to the user in a short bullet list and ask for
   confirmation. Do NOT proceed until the user confirms.

5. **Create the branch** (if there's an issue: `<N>-<slug>`; otherwise pick a
   descriptive slug from `main`):
   ```
   git checkout main && git pull && git checkout -b <branch>
   ```

6. Once scope is confirmed, move to Phase 2. From here on, the user should not
   need to intervene unless a review-blocker question arises.

---

### Phase 2: Planning (subagent — Opus)

Spawn a subagent (use `general` agent, request Opus model) with this prompt
structure. Include ALL the context it needs because it starts fresh:

```
You are planning a feature for the HTS project (Hard To Submit).
Working directory: /Users/thdr/www/personal/hts

## Context files to read FIRST (read all before planning):
- AGENTS.md (root)
- apps/ios/AGENTS.md (if iOS work)
- apps/api/AGENTS.md (if API work)
- docs/design/app-design-system.md (if UI work)
- packages/design-tokens/app-tokens.json (if UI work)
- Any ADRs mentioned in the scope

## Scope
<paste the confirmed scope summary here>

## Your task
1. Read all context files listed above.
2. Read the existing code in the areas that will change to understand current
   patterns and structure.
3. Write a detailed implementation plan as a Markdown file at:
   docs/superpowers/plans/<date>-<slug>-plan.md
4. The plan MUST include:
   - Summary of what changes and why
   - Ordered list of implementation steps (specific files, functions, types)
   - Database changes (if any): migration SQL, schema parity notes
   - API changes (if any): new/changed routes, request/response shapes
   - iOS changes (if any): which screens, models, views, persistence layers
   - Design token changes (if any)
   - Test strategy: what to test and where
   - Risks or open questions
5. The plan must be concrete enough that another agent can implement it
   without needing to make architectural decisions.
6. Commit the plan file: git add && git commit -m "📝 Add implementation plan for <feature>"
```

When the planning subagent finishes, read the plan file it created. If the plan
has open questions that only the user can answer, ask them now before proceeding.
Otherwise, move to Phase 3.

---

### Phase 3: Coding (subagent)

Spawn a `general` subagent to implement the code. Include the full plan in the
prompt and all necessary context:

```
You are implementing a feature for the HTS project (Hard To Submit).
Working directory: /Users/thdr/www/personal/hts
Branch: <current branch>

## Context files to read FIRST:
- AGENTS.md (root) — conventions, glossary, commit style, verification
- apps/ios/AGENTS.md (if iOS)
- apps/api/AGENTS.md (if API)
- docs/design/app-design-system.md (if UI)

## Implementation Plan
<paste the full plan content here>

## Your task
1. Read the context files and the plan.
2. Implement each step in the plan, in order.
3. Follow HTS conventions strictly:
   - Code in English, UI text in pt-BR (String Catalog)
   - Use only design tokens (Color.hts.*, Font.hts(...), HTSSpacing, etc.)
   - Gitmoji commits, small and incremental, one per logical step
   - No AI co-author lines
   - UUIDv7 for new PKs, athlete_id on every user table
   - Derived values (XP, level, rank) are never columns
4. After implementing, run a quick sanity check:
   - If API changes: pnpm --filter api test
   - If iOS changes: make ios-format && make ios-lint
   - If schema/routes changed: pnpm --filter api contracts:generate && pnpm sync:shared
5. Fix any obvious errors from the sanity check.
6. Do NOT merge. Do NOT run the full test suite. Just implement and commit.
```

When the coding subagent finishes, move to Phase 4.

---

### Phase 4: Code Review (subagent — up to 3 rounds)

This phase loops: review → fix → re-review, up to 3 times maximum.

For each round, spawn a `general` subagent:

```
You are a senior code reviewer for the HTS project (Hard To Submit).
Working directory: /Users/thdr/www/personal/hts
Branch: <current branch>

## Context to read FIRST:
- AGENTS.md (root) — all conventions
- apps/ios/AGENTS.md (if iOS changes in diff)
- apps/api/AGENTS.md (if API changes in diff)
- docs/design/app-design-system.md (if UI changes in diff)

## Your task
1. Read the context files to understand the project conventions.
2. Run: git diff main..HEAD
   to see ALL changes in this branch.
3. Review the diff critically. Check for:

   **Correctness:**
   - Does the code do what the plan says?
   - Are there logic bugs, off-by-one errors, race conditions?
   - Are database queries filtering by athlete_id?
   - Are derived values computed, not stored?

   **Conventions:**
   - Gitmoji commits, English code, pt-BR UI text?
   - Design tokens only (no hardcoded colors, sizes, spacing)?
   - GRDB queries using uuid.sql for ID comparisons?
   - snake_case table/column names matching Postgres?

   **Quality:**
   - Missing error handling?
   - Unnecessary complexity?
   - Missing tests for important logic?
   - Accessibility concerns in UI?

   **Design:**
   - Minimalist, no visual pollution (ADR 0043)?
   - Blue (primary) only for buttons/progress/selection, never text?
   - No shadows, gradients, or glow (except level-up window)?
   - System font, no caps, no leading zeros?

4. Write your review as a JSON object to stdout with this structure:
   {
     "verdict": "approve" | "request_changes",
     "issues": [
       {
         "severity": "critical" | "major" | "minor" | "nit",
         "file": "path/to/file",
         "line": 42,
         "description": "What's wrong",
         "suggestion": "How to fix it"
       }
     ],
     "summary": "Overall assessment in 2-3 sentences"
   }

   Only use "approve" if there are zero critical/major issues.
   Minor and nit issues can be noted but don't block approval.
```

**After each review round:**
- If verdict is `"approve"`: move to Phase 5.
- If verdict is `"request_changes"` and round < 3:
  - Spawn another `general` subagent to fix the issues:
    ```
    You are fixing code review issues for the HTS project.
    Working directory: /Users/thdr/www/personal/hts
    Branch: <branch>

    Read AGENTS.md first for conventions.

    ## Review Issues to Fix
    <paste the issues array here>

    Fix each critical and major issue. Fix minor issues where easy.
    Nit issues are optional. Commit each fix with appropriate gitmoji.
    Do NOT change anything the review didn't flag.
    ```
  - After fixes, loop back to review (next round).
- If round = 3 and still not approved: proceed to Phase 5 anyway but warn the
  user about remaining issues.

---

### Phase 5: Finalize (this agent — automated)

This phase runs the full verification, merges, and builds for device install.

1. **Run the full verification suite** (from AGENTS.md):
   ```bash
   # TS checks (always)
   pnpm test && pnpm lint && pnpm typecheck

   # If web changes
   pnpm --filter web build

   # If iOS changes
   make ios-format && make ios-lint && make ios-test

   # If schema/routes/tokens changed
   pnpm --filter api contracts:generate && pnpm sync:shared
   git status --short  # must have no uncommitted generated files
   ```

   If any check fails, fix it, commit, and re-run. If the fix is non-trivial,
   do a quick self-review of the fix.

2. **Commit any remaining generated files:**
   ```bash
   git add -A && git diff --cached --quiet || git commit -m "🔧 Update generated files"
   ```

3. **Squash merge to main:**
   ```bash
   git checkout main
   git pull
   git merge --squash <branch>
   git commit -m "<gitmoji> <feature summary>"
   ```
   If there's a GitHub issue, add `Closes #<N>` to the commit body.

4. **Push:**
   ```bash
   git push origin main
   ```

5. **Clean up the branch:**
   ```bash
   git branch -d <branch>
   ```

6. **If the feature has iOS changes, ask the user:**
   > "Feature merged. Quer que eu instale no iPhone? (precisa estar conectado e desbloqueado)"

   If yes:
   ```bash
   make ios-device
   ```

7. **Report to the user:**
   - What was implemented (brief summary)
   - Commits made
   - Review rounds and what was fixed
   - Any remaining nits or known limitations
   - If there was a GitHub issue, confirm it was closed

---

## Important Rules

- **Never ask the user anything after Phase 1** unless there's a true blocker
  (ambiguity that only they can resolve, or a failing test that seems like a
  pre-existing issue).
- **Every subagent prompt must include the working directory** and instructions
  to read AGENTS.md — subagents start with zero context.
- **Commits use gitmoji**, English, imperative mood, no AI co-author.
- **If a phase fails catastrophically** (e.g., tests fail and you can't fix
  after 3 attempts), stop and report to the user with full details.
- **The pipeline respects production safety**: never touch production DB,
  never run db:seed or db:reset against production.
- **Move the GitHub project card** if there's an issue:
  ```bash
  gh issue edit <N> --add-label "in-progress"  # at Phase 3 start
  ```
