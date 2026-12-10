---
name: feature-status
description: Reads a feature's docs/features/<slug>/feature.md and checks every artifact it links (PRD, plan, design spec, screens, API spec, fixtures, tests, MRs) against what actually exists in the repo and design tools, then reports what is done, stale, missing, and the next skill to run. Read-only except fixing feature.md links with approval. Use when the user asks for feature status, progress, "where are we", or wants to resume a feature.
disable-model-invocation: true
---

# feature-status

Show where a feature stands and catch drift between `feature.md` and reality.

## Steps

1. **Pick the feature:** if not named, list `docs/features/*/feature.md` with their `Status` and ask.
2. **Read** `feature.md`, `PRD.md`, `implementation-plan.md`.
3. **Check each artifact:**

| Artifact | Check |
|---|---|
| PRD / plan | File exists; `Status`; open questions left |
| Design spec / screens | Prefer `docs/features/<slug>/design/`; link opens (Figma `get_metadata`, FigCraft `open_file`/`collab.openFile` + `get_node`); page/node still exists |
| API spec | Prefer `docs/features/<slug>/api/`; board opens (`<slug>-api.figcraft` or FigJam); `api-spec.md` / `data-contract.md` and `catalog.json` exist; operation ids and paths match across catalog and mirror. `docs/api/conventions.json` exists once any catalog exists. Report code that disagrees with the catalog as drift — do not edit the catalog |
| Code | Files listed in the plan exist; `git log --oneline -- <paths>` for recent work |
| Tests / fixtures | Fixture files exist per API response case; tests reference PRD IDs |
| MRs | Linked PR/MR state (open / merged) via `gh` / `glab` / Bitbucket API when available |
| Traceability | Plan's requirement table: FR/EC IDs without design, API, code, or test |

4. **Report:**

```markdown
# <Feature> — <Status>

| Step | Skill | State | Notes |
|---|---|---|---|
| PRD | brainstorm | ✅ Approved | |
| Design spec | design-spec | ⚠️ Stale | Spec changed after screens were built |
| Screens | create-design | ❌ Missing | |

## Drift found
- <link in feature.md that is broken or outdated>

## Requirements without coverage
- FR-3: no test

## Next step
Run `<skill>` — <why>
```

5. **Fix links only with approval:** offer to update broken/outdated entries in `feature.md`. Never change other files.
