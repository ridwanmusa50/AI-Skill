---
name: develop
description: Implements a feature from its screen design (Figma link or FigCraft file) and the API spec (board or markdown mirror), following the project's existing architecture when it is sound or proposing an industry-standard alternative backed by official language/framework guidance, with performance and adaptive layouts (small/medium/large phones, foldables) built in. Requires CodeGraph (init index + MCP install if missing) before mapping structure. Plans and confirms before editing and never commits. Use when the user gives a design link and API spec and asks to build, implement, or code the feature or screen.
disable-model-invocation: true
---

# develop

Turn approved design + API spec into production code that fits the codebase.

**Design tool** (from `feature.md`):
- Figma → load `figma-design-to-code` before `get_design_context`; `get_screenshot` for visuals.
- FigCraft → `design_context {ids}` (tokens, components, `responsive` marks), `run_command inspect.code {language}` (Flutter / SwiftUI / Jetpack Compose output as a **reference only**), `component_mappings` for linked code components, `run_command file.exportLayers {layout: "flutter" | "ios" | "android"}` for assets, `compare_design` to check the built screen against the frame.

**Other skills:** React/Next → `vercel-react-best-practices`; shadcn → `shadcn`; Supabase → `supabase`.

## Rules

- Plan → confirm → implement. No edits before the user approves the plan.
- **API catalog is the contract.** Read `docs/api/conventions.json` and `docs/features/<slug>/api/catalog.json` before opening clients or the full mirror. Implement that shape. Do not edit either JSON file from code. If the code cannot match the catalog, stop and send the user to `create-api-spec`.
- **CodeGraph is required** for this skill. If the project index or MCP tool is not set up yet, set it up before mapping structure (see step 0). Do not skip to grep/read-first exploration while setup is still missing.
- Follow existing architecture, state management, DI, and folder structure. Keep an existing name when you call or extend that symbol. Deviate from the architecture only with a stated reason and an official/industry source; ask first.
- **New names come from the objective.** Before naming a variable, function, parameter, property, class, interface, object, enum, or constant, state what that thing is for, then spell that objective in full words. camelCase for values and functions. PascalCase for types (same words). UPPER_SNAKE_CASE for constants. No shortforms (`cfg`, `btn`, `txn`, `amt`, `flag`, `status`, `data`, `tmp`). A boolean starts with `is` (state), `has` (possession), `can` (ability or permission), `should` (decision or intent), or `did`/`was` (past event). Phrase it positively: `isEnabled`, not `isNotDisabled`. `isVerified` says what true means; `flag` does not.
- Use design tokens/theme from code (mapped from the spec's variables). No hard-coded colours, sizes, or strings — strings go to the localization files.
- Change only what the feature needs. No drive-by refactors.
- Never `git commit` or `git push`.

## Workflow

```
- [ ] 0. Ensure CodeGraph
- [ ] 1. Load inputs
- [ ] 2. Map existing structure
- [ ] 3. Plan + confirm
- [ ] 4. Implement data layer
- [ ] 5. Implement UI + states
- [ ] 6. Verify
- [ ] 7. Update feature.md + handoff
```

### 0. Ensure CodeGraph
Develop needs local code intelligence before planning. Check and fix in order; say briefly what you found and what you ran.

**Index location (mandatory):** the CodeGraph folder is **always inside this feature's project**:

```
<projectRoot>/.codegraph/     # e.g. atlas-retail-app-android/.codegraph/
```

- `<projectRoot>` = the app/repo that owns `docs/features/<slug>/` (the workspace you are implementing in).
- **Never** create or use a `.codegraph/` under home, `Documents/`, a sibling design-only folder, FigCraft sandbox, `~/.agents/`, or another product's repo.
- Pass that path explicitly when needed: `codegraph init <projectRoot>`, `codegraph status <projectRoot>`, `codegraph explore …` with cwd / path set to `<projectRoot>`.

| Check | Missing → do this |
|---|---|
| CLI available (`codegraph --version`) | Tell the user CodeGraph CLI is required; stop with install link / ask them to install. Do not continue without it. |
| Project index (`<projectRoot>/.codegraph/`) | From / with path `<projectRoot>`, run `codegraph init <projectRoot>`, then `codegraph telemetry off`. Wait for the initial index to finish (large repos can take a few minutes). Confirm `.codegraph/` appeared **inside** `<projectRoot>`. Never commit `.codegraph/`. |
| MCP tool usable (`codegraph_explore` / `user-codegraph` namespace in this session) | Run `codegraph install -y` (wires the agent MCP; the **index still lives only under `<projectRoot>/.codegraph/`**). If the tool still does not appear, tell the user to reload the MCP / Cursor window, then retry. |
| Index healthy | Prefer `codegraph status <projectRoot>`; if stale or empty after init, `codegraph sync <projectRoot>` or `codegraph index <projectRoot>`. |

This step overrides the global “don’t run `codegraph init` unprompted” default **for `/develop` only** — setup is part of the skill. If the user refuses setup, stop and do not implement from a blind grep crawl.

After setup: use `codegraph_explore` (or CLI `codegraph explore`) **against this project’s index** for structure questions. Fall back to Grep/Read only for strings, XML/resources, build files, or SDK binaries the index does not cover.

### 1. Load inputs
- `feature.md`, `PRD.md`, `implementation-plan.md` (which phase is this?). Paths: feature root + `design/` + `api/` under `docs/features/<slug>/` when those artifacts exist.
- Design: each screen/state node at every size class (see **Design tool** above), plus `docs/design-system.md` for size classes and tokens.
- API: `docs/api/conventions.json` and `docs/features/<slug>/api/catalog.json` (operations and `types` for this screen). Open the mirror (`api-spec.md` or `data-contract.md`) only for the sample body of an operation whose catalog entry is missing a field. Do not load the board or scan other features' clients to learn the envelope.

### 2. Map existing structure
Find a similar existing feature and use it as the template (layers, file names, state pattern, error handling, navigation, DI, tests). **Require CodeGraph** from step 0 — call `codegraph_explore` for the analogous journey/module and call paths. Note anything that's below standard.

### 3. Plan + confirm
Present: files to add/change, layer by layer; models/DTOs from the API spec; state model (Loading / Empty / Error / Success); navigation; reused components; any proposed deviation with reason and source (e.g. Flutter docs, Android Developers, Apple HIG, Kotlin/Swift/Dart style guides). Wait for approval.

### 4. Data layer
Models matching `catalog.json` `types` and the operation's `success` / `empty` / `errors` (nullability, enums, dates, money as integer minor units or decimal — never float). API client methods, repository/service, and error mapping follow that catalog and `conventions.json`. If an existing client disagrees with the catalog, report the drift and keep the catalog unchanged.

### 5. UI + states
Build every state in the design spec's state matrix. Match iOS/Android behaviour differences from the spec. Accessibility: semantic labels, touch targets, dynamic text.

**Adaptive layout** (follow the spec's "Layout per size class"):
- Branch on available width, not device model: Flutter `LayoutBuilder`/`MediaQuery.sizeOf`; Android `WindowSizeClass` (Compose `currentWindowAdaptiveInfo`); iOS size classes / `GeometryReader`.
- Foldables (Android): Jetpack WindowManager / Flutter display features for hinge and posture; keep state across fold/unfold (configuration changes must not reset the screen, input, or scroll).
- Respect font scale; no fixed heights on text containers; keyboard-safe CTAs on small screens.

### Performance checklist
- No work in build/render paths (heavy parsing, formatting, allocations); memoize/`const` where the framework supports it.
- Lists are lazy/virtualized; stable keys; images sized and cached.
- Network: cancel on dispose, debounce input, avoid duplicate requests, paginate.
- Heavy work off the main/UI thread (isolates/coroutines/async).
- Dispose controllers, streams, and listeners.

### 6. Verify
Run the project's analyzer/linter, type check, build, and existing tests. Fix what this change broke. Report anything that was already failing.

### 7. Handoff
Update `feature.md` (code status, key files). Summarize changes with file links and suggest next steps: `create-unit-test`, `review-code`.
