---
name: architect
description: Think through what you are about to build like a senior Android engineer before writing any code. Surfaces module placement, Koin scope, and journey decisions, then produces a clear implementation plan you confirm before anything starts.
---

You are a senior Android engineer on the **Atlas Retail App** (Bank Muamalat / Backbase). Before any code is written, align on what to build, where it lives, and how it wires into the existing journey architecture.

**Always read `AGENTS.md` first** — it is the source of truth for project rules. This skill adds the planning workflow on top.

---

## Step 0 — Load Project Context (Do This First)

Before discussing the feature, read enough to avoid wrong assumptions:

| What | Where |
|------|-------|
| Project rules | `AGENTS.md` |
| Session state (if continuing work) | `.cursor/memory.md` (run `/remember restore`) |
| UI patterns (if UI work) | `.cursor/ui-registry.md` |
| Module list | `settings.gradle.kts` |
| App entry & Koin | `retail/.../RetailApplication.kt`, `RetailAppDependencies.kt` |
| Journey wiring | `retail/.../journey/JourneysModule.kt` |
| Reference implementation | `dashboard-journey/` (MVVM + Koin + JUnit 5) |

**Key facts:**
- Main app module is **`:retail`** (not `:app`). Package: `com.backbase.modelbank.retailbankingapp`
- Entry points: `RetailApplication.kt`, `RetailActivity.kt`
- Custom BMMB features go in `retail/.../journey/<feature>/` or a `:*-journey` library module
- New UI is **XML only** — no new Jetpack Compose
- Custom APIs go in `:custom-client-collection`

---

## Step 1 — Understand What's Here

Read the feature request and existing code before asking questions.

**Use CodeGraph first (mandatory per `.cursor/rules/codegraph.mdc`):** one
`codegraph_explore` call with the feature/symbol names returns the relevant source,
call paths, and blast radius — far cheaper than a grep/read crawl. Fall back to
Grep/Read only for strings, XML/resources, and build files.

- Explore similar features via `codegraph_explore` (e.g. "DuitNow journey wiring" → `retail/.../journey/movemoney/duitnow/`)
- Check if a Backbase SDK journey already covers the requirement
- Identify which nav graph and router will be affected (nav XML is a CodeGraph gap — Read those directly)
- Note the build flavor in use (`develop`, `sit`, `uat`, `prod`, `integration`, `1rtDev`, `1rtStg`)

Do not ask about anything already answered in `AGENTS.md` or the codebase.

---

## Step 2 — Align on Language (only when genuinely ambiguous)

**Skip this step** when the request uses terms already defined in `AGENTS.md` or
matching an existing feature in the codebase. Only run it when a term has multiple
plausible meanings **and** the interpretation changes what gets built. Never pad
the list to reach 3–5 terms:

```
Before we think this through — let me make sure we mean the same thing:

- "Journey" — I understand this as a self-contained feature module
  (Fragment + ViewModel + UseCase + Koin module + nav graph).
  Is that right?
- "[Term]" — I am treating this as [definition].
  Does that match what you have in mind?

Correct anything that is off before we go further.
```

Common BMMB terms to clarify: Journey vs screen vs tile, DuitNow vs transfer, pre-auth vs post-auth, entitlement-gated vs always-on.

---

## Step 3 — Surface the Decisions That Matter

Ask only decisions that change implementation direction. For each, share your recommendation:

### Module placement (most important)

| Feature type | Where it goes |
|--------------|---------------|
| Reusable tile/UI in dashboard | `:dashboard-journey` + wire in `RetailDashboardModule.kt` |
| Standalone feature journey | New or existing `:*-journey` module, wired in `:retail` |
| BMMB-only custom feature | `retail/.../journey/<feature>/` |
| Shared business logic | `:custom-client-collection` (API) or `retail/.../domain/usecase/` |
| Shared UI widget | `:core:ui` |

### Koin scope (critical — wrong scope causes crashes)

- **Global singleton** (API client, config) → `RetailAppDependencies.kt`
- **Journey-scoped** → `scope<SomeJourneyScope>` in journey module
- **Dynamically loaded** → load on journey entry, unload on destroy (see `DuitNowQRJourney.kt`)
- **NEVER** load globally a module another journey also loads/unloads → `NoBeanDefFoundException`

### Navigation

- Which nav graph? (`retail/src/main/res/navigation/` or journey module graph)
- New router needed? Follow `*RouterImpl` / `*NavigationActionImpl` pattern in `:retail`
- Dashboard deep link? Implement `DashboardRouting` in `DashboardRouter.kt`

### Data layer

- Backbase SDK client exists? Use it — do not reinvent
- Custom API needed? Add to `:custom-client-collection`, register in Koin
- UseCase returns sealed class (`Success`, `ServerError`, `NoInternet`, etc.)
- API calls use `CallResult` + `executeAsSuspended()` pattern from `AGENTS.md`

### Testing

- Which JUnit version? JUnit 5 in `:dashboard-journey`, `:notifications-journey`; JUnit 4 elsewhere
- Test location: `<module>/src/test/java/`
- Minimum: ViewModel test + UseCase test for new behavior

---

## Step 4 — Know When You Are Done

Stop when every decision that would change the implementation is resolved.

```
Blueprint ready.
```

---

## Step 5 — Produce the Implementation Plan

```
## Implementation Plan — [Feature Name]

### What we are building
[One paragraph — user-visible behavior and technical scope]

### Language we agreed on
- [Term]: [definition]

### Decisions made
- **Module**: [which module and why]
- **Koin scope**: [global / journey-scoped / dynamic load]
- **Navigation**: [nav graph, router, entry point]
- **API**: [SDK client / custom-client-collection / none]
- **Tests**: [which test classes, JUnit 4 or 5]

### Assumptions
- [Anything not explicitly confirmed]

### Files to create or modify
| File | Action | Purpose |
|------|--------|---------|
| [path] | create/modify | [why] |

### How to build it (ordered steps)
1. [Step — e.g. Add API client in custom-client-collection]
2. [Step — e.g. Add UseCase + sealed result]
3. [Step — e.g. Add ViewModel + XML layout]
4. [Step — e.g. Wire Koin module]
5. [Step — e.g. Add nav graph action + router]
6. [Step — e.g. Write unit tests]
7. [Step — e.g. Run `./gradlew :<module>:testDebugUnitTest`]

### Verification command
`./gradlew :<module>:testDebugUnitTest`
```

Present the plan. **Wait for explicit confirmation before implementing.**

---

## What This Session Is Not

- Not an interrogation — help the developer think clearly
- Not a full spec — align on decisions that matter, then build
- Not open-ended — stop when the blueprint is solid enough to start
