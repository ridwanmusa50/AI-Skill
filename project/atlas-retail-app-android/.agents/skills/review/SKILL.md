---
name: review
description: After building a feature, verify it matches the plan, respects Atlas journey architecture (MVVM, Koin, CallResult), passes tests, and is production-ready. Reports issues — does not fix unless asked.
---

Building is not done when it compiles. It is done when it is **correct** for this codebase.

Run after every feature, before moving on. Read `AGENTS.md` as the benchmark.

---

## What This Skill Does Not Do

It reports. It does not fix unless the developer asks.

---

## Step 1 — Establish the Benchmark

Read in order:

1. Implementation plan from `/architect` (if exists)
2. Feature request / task description
3. `AGENTS.md` — all 10 development rules
4. `.cursor/memory.md` — session decisions (if exists)

If no plan exists, ask what the feature should do before reviewing.

---

## How to Run — Delegate, Don't Crawl

Keep the main context lean:

- **Delegate Layer 2 (architecture) and Layer 4 (tests/readiness) to readonly
  subagents** (`generalPurpose`, `readonly: true`) launched in one parallel batch.
  Each prompt must name the changed files explicitly (the subagent can't see this
  conversation), include the layer's checklist below, and require the return
  format `[severity] file:line — issue` or `PASS`. Layers 1 and 3 are cheap —
  check them yourself against the plan and the diff.
- **Use CodeGraph for structure**: verifying layer separation, Koin scope, and
  caller impact is one `codegraph_explore` call, not a file crawl. Grep/Read only
  for XML layouts, nav graphs, and resources.
- **Division of labor with `/4-axis-review`**: when both skills run at feature
  finish, this skill owns *plan alignment + Atlas journey architecture + code
  quality*; `4-axis-review` owns *performance, security, test gaps, dead code*.
  Do not duplicate its axes here — reference its report instead.

---

## Step 2 — Review in Four Layers

### Layer 1 — Plan alignment

- Every requirement implemented?
- Scope respected — no unrequested features?
- Planned decisions reflected (module, Koin scope, nav, API)?

### Layer 2 — Journey architecture (Atlas-specific)

Check each rule from `AGENTS.md`:

| Rule | Check |
|------|-------|
| **Journey Law** | Code in `:*-journey` or `retail/.../journey/<feature>/` — not in `RetailActivity` / `RetailApplication` |
| **XML First** | New UI is XML layouts — no new Compose |
| **Layer separation** | View = UI only; ViewModel = state + UseCase calls; UseCase = API + sealed results |
| **Koin scope** | No globally loaded module that journeys also unload; correct scope type |
| **CallResult pattern** | API errors mapped to `NoInternet`, `ServerError`, etc. — not swallowed |
| **Backbase SDK priority** | SDK used where available; custom API only in `:custom-client-collection` |
| **Core shared packages** | No duplicate helpers/formatters/UI that already exist in `:core:util` / `:core:ui`; new shared code lives there |
| **Navigation** | `navigateSafe()` used; actions in correct nav graph; router follows `*RouterImpl` pattern |
| **Security** | No sensitive data logged; `FLAG_SECURE` on sensitive screens if applicable |

**Reference implementation:** Compare structure to `dashboard-journey/`:
```
view/ → viewmodel/ → usecase/ → koin/ → res/layout/ → res/navigation/
```

### Layer 3 — Code quality & consistency

- Naming: `*UseCase`, `*UseCaseImpl`, `*ViewModel`, `*Module`, `*Router`, `*Api`
- Sealed classes for state and results (not enums)
- `StateFlow` preferred over `LiveData` for new ViewModels
- UI uses design tokens from `:core:ui` — no hardcoded colors/dimens
- Reuses `:core:util` / `:core:ui` (no local reimplementation of shared helpers — see AGENTS rule **7b** and `.cursor/rules/22-core-shared-packages.mdc`)
- Also check **module / feature** `utils/`, `ext/`, `common/`, and existing open/`protected` helpers before keeping a new local helper
- On `/simplify`, the reuse subagent **must** search `:core:util` → `:core:ui` → module utils (see project command `.cursor/commands/simplify.md`)
- Check `.cursor/ui-registry.md` if UI was involved
- No drive-by refactors unrelated to the feature

### Layer 4 — Tests & production readiness

**Tests (mandatory for new features):**

| Layer | What to verify |
|-------|----------------|
| ViewModel | MockK UseCases, `StandardTestDispatcher`, state transitions via `StateFlow` |
| UseCase | Mock API, `CallResult` → sealed class mapping |
| Module | Koin module definition test if new module added |

**Run the correct test command:**

```bash
./gradlew :retail:testDevelopDebugUnitTest          # :retail (JUnit 4)
./gradlew :dashboard-journey:testDebugUnitTest      # JUnit 5
./gradlew :upcoming-payments-journey:testDebugUnitTest
./gradlew :custom-client-collection:testDebugUnitTest
```

**Production readiness:**

- Loading, empty, and error states handled in UI
- No obvious NPE paths (nullable handling)
- Edge cases: no internet, user abort, server error
- No debug logs with sensitive data
- Entitlement gating respected if feature is gated

---

## Step 3 — Report

```
## Review — [Feature Name]

### Layer 1 — Plan alignment
[PASS / ISSUES FOUND]
- [gap or extra scope item]

### Layer 2 — Journey architecture
[PASS / ISSUES FOUND]
- [rule violated — file:line — explanation]

### Layer 3 — Code quality
[PASS / ISSUES FOUND]
- [naming, tokens, pattern drift]

### Layer 4 — Tests & production readiness
[PASS / ISSUES FOUND]
- [missing tests, unhandled states, test command result]

### Summary
[X] issues found across [Y] layers.

[Ready to ship / Resolve above before moving on]
```

---

## Step 4 — Severity Labels

**Critical — fix before merge**
- Journey Law violation (logic in Activity/Application)
- Koin scope bug (will crash at runtime)
- Missing error handling causing silent failure
- Planned functionality completely missing
- No unit tests for new ViewModel/UseCase

**Important — fix soon**
- Hardcoded colors/dimens instead of tokens
- Wrong module placement (works but wrong architecture)
- Missing loading/empty/error UI states
- LiveData used where StateFlow is standard for new code

**Minor — fix when convenient**
- Naming inconsistency
- Missing Koin module test
- Test naming not backtick-style

Label every issue with severity.

---

## Step 5 — Let the Developer Decide

Stop after the report. Wait for:

- "Fix issue X"
- "Issue Y is intentional, ignore"
- "All good, move on"

---

## Quick Checklist (Copy for Fast Reviews)

```
[ ] Feature in correct module (journey law)
[ ] View / ViewModel / UseCase separated
[ ] Koin scope correct (no global/unload conflict)
[ ] CallResult → sealed class mapping
[ ] navigateSafe() for navigation
[ ] XML layout (no new Compose)
[ ] Design tokens from core:ui (no hardcoded hex)
[ ] ViewModel test exists
[ ] UseCase test exists
[ ] ./gradlew :<module>:testDebugUnitTest passes
[ ] No sensitive data in logs
```

---

## The Standard

The question is not "does it compile?"

The question is "does it belong in this codebase and will it survive the next journey navigation?"

Working and correct are not the same thing.
