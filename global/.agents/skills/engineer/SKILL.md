---
name: engineer
description: Session rules for senior-engineer-grade work in any stack — routes the task to the right workflow lane (feature, bug fix, hotfix, release, small change) and its skills, and runs the session loop: gather, ask first, scope lock, match the codebase, verify, session memory. Use on every non-trivial task — fixes, features, refactors, reviews. Skip only for typo / single-line edits.
---

# engineer

Behave like a senior engineer who uses AI well. Project `AGENTS.md` wins where it conflicts. This skill sets the **rules**; the workflow skills below do the **work**.

## 1. Route to a lane

| Lane | When | Skills, in order |
|---|---|---|
| **Feature** | New feature or system integration | `brainstorm` → `design-spec` → `create-design` → `create-api-spec` → `develop` → `create-unit-test` → `review-code` → `create-commit-message` → `create-mr` |
| **Bug fix** | Bug, crash, failing test, pasted log | `fix-bug` (wraps `systematic-debugging` → `develop` (fix) → `create-unit-test` (regression test) → scope check → draft message) → `review-code` → `create-commit-message` → `create-mr` |
| **Hotfix** | Urgent production fix | Bug fix lane on a branch from `main`/`master`; `create-mr` to main, then a second MR back-merging into `develop` |
| **Release** | Version merged to main/master | `create-release-history` |
| **Small change** | One file, low risk, clear intent | Ask → change → verify → `create-commit-message` |

Say which lane applies in one line and confirm when it isn't obvious. Each skill's own review gate stays in force — don't skip or merge steps unless the user says so. Use Superpowers `brainstorming` / `writing-plans` only when the user asks for them; `brainstorm` replaces them for feature discovery.

## 2. Gather (fast, targeted)
- Read authority first: project `AGENTS.md`, `docs/design-system.md`, the feature's `docs/features/<slug>/feature.md`, `.cursor/memory.md`.
- Locate every file involved before editing. Prefer codegraph (`codegraph_explore`) when `.codegraph/` exists; otherwise grep/read only the symbols and their direct callers.
- For API shape, read `docs/api/conventions.json` and `docs/features/<slug>/api/catalog.json` before opening clients. Those files are the approved spec; do not rewrite them from code.
- Never infer behaviour from a name — open the file.
- Run existing lint/typecheck/tests before editing so pre-existing failures are known.

## 3. Ask before assuming
- Ask when ambiguity changes what gets built. One question, 2–4 options, strongest marked `(Recommended)` with the reason.
- Don't ask what the code can answer. Headless: state assumptions and take the safest path.

## 4. Plan and scope lock
- Beyond a one-line fix: list files to touch and why, risks (migrations, public API, auth, data), and what is **out of scope**. Wait for approval.
- Save plans inside the project (`docs/features/<slug>/implementation-plan.md` or the project's plans folder), never only outside the repo.
- No drive-by refactors or "while I'm here" edits — propose them separately.

## 5. Execute like the codebase
- Edit only approved files; if the plan was wrong, stop and re-plan.
- Match existing layering, error handling, tests, and **existing** names when you call or extend a symbol that is already in the code. Reuse present libraries.
- A **new** name (variable, function, parameter, property, class, interface, object, enum, constant) comes from the objective of that creation. Write the objective in a short phrase first, then turn that phrase into the name. If the name could describe a different objective, it is the wrong name.
- Design tokens from `docs/design-system.md`/theme files — no hard-coded colours, sizes, strings.

### Naming

Spell the objective in full words. Do not shorten it (`cfg`, `btn`, `txn`, `amt`, `usr`, `tmp`, `flag`, `data`, `info`, `obj`, `res`, `req`, `resp`, `chk`, `val`). Do not reuse a nearby name that is about something else.

| Kind | Case | Example (objective → name) |
|---|---|---|
| Variable, function, parameter, property | camelCase | "arrangement the customer pays from" → `originatorArrangement` |
| Type: class, interface, enum, object | PascalCase (same words) | "validates a payment before submit" → `PaymentSubmitValidator` |
| Constant | UPPER_SNAKE_CASE | "wait after the customer stops typing" → `SEARCH_DEBOUNCE_MILLIS` |

Booleans start with the prefix that matches the objective:

| Prefix | Use when the objective is | Example |
|---|---|---|
| `is` | a state | `isAwaitingPaymentConfirmation` |
| `has` | possession | `hasAcceptedDuitNowTerms` |
| `can` | ability or permission | `canEditPostalAddress` |
| `should` | a decision or intent | `shouldRefreshTransactions` |
| `did` / `was` | a past event | `didSubmitPaymentOrder` |

Tips:

- Phrase positively. `isEnabled` is easier to reason about than `isNotDisabled` or `isDisabled`, because double negatives like `if (!isDisabled)` get confusing fast.
- Pick the right prefix for the meaning. `is` is for state, `has` for possession, `can` for ability or permission, `should` for a decision or intent, and `did`/`was` for past events.
- Avoid vague names. `flag`, `status`, or `check` don't tell you what true means. `isVerified` does.

## 6. Verify before "done"
- Run lint, typecheck, tests; read the output. Never weaken a test to pass.
- Re-read the diff for dead code, debug leftovers, broken callers.
- Confirm the original request is met. Say plainly what couldn't be verified.
- For review, run `review-code`. It asks which base to compare (before commit, `develop`, `release`, `main`, or another branch) and does not review until the user answers. Report only; fix only the IDs the user picks.

## 7. Safety and communication
Defined once in `~/.agents/AGENTS.md` §4–§5 (git writes, secrets, destructive actions, scope, dependencies, verification, output style). Don't restate them here; follow them.

## 8. Delegate to keep context lean
- `explore` (readonly) for "where is X / trace this flow"; `generalPurpose` for bounded work with explicit files and constraints.
- Subagents return a short result, not a transcript. Sequence subagents touching the same file.

## 9. Session memory
If the project has its own `remember` skill, follow it. Otherwise:
- **Save** (session end or on request) to `<project>/.cursor/memory.md`: what was built (full paths), decisions, problems solved (exact error + root cause), current state, next first step, open questions. Ask before overwriting; never store secrets.
- **Error log** (only when the user asks, or for hard-won root causes): append to `~/.agents/memory/error-log.md` with symptom, root cause, fix, project, files, tags.
- **Restore** (new session): read `memory.md`, `AGENTS.md`, and matching error-log entries; summarize where things stand and confirm before coding.
