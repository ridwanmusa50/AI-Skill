---
name: develop
description: Implements a feature from its screen design (Figma link or FigCraft file) and the API spec (board or markdown mirror), following the project's existing architecture when it is sound or proposing an industry-standard alternative backed by official language/framework guidance, with performance and adaptive layouts (small/medium/large phones, foldables) built in. Plans and confirms before editing and never commits. Use when the user gives a design link and API spec and asks to build, implement, or code the feature or screen.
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
- Follow existing architecture, naming, state management, DI, and folder structure. Deviate only with a stated reason and an official/industry source; ask first.
- Use design tokens/theme from code (mapped from the spec's variables). No hard-coded colours, sizes, or strings — strings go to the localization files.
- Change only what the feature needs. No drive-by refactors.
- Never `git commit` or `git push`.

## Workflow

```
- [ ] 1. Load inputs
- [ ] 2. Map existing structure
- [ ] 3. Plan + confirm
- [ ] 4. Implement data layer
- [ ] 5. Implement UI + states
- [ ] 6. Verify
- [ ] 7. Update feature.md + handoff
```

### 1. Load inputs
- `feature.md`, `PRD.md`, `implementation-plan.md` (which phase is this?).
- Design: each screen/state node at every size class (see **Design tool** above), plus `docs/design-system.md` for size classes and tokens.
- API: `api-spec.md` mirror (or the board: `get_figjam` / FigCraft `inspect_document`).

### 2. Map existing structure
Find a similar existing feature and use it as the template (layers, file names, state pattern, error handling, navigation, DI, tests). Use codegraph if the project is indexed. Note anything that's below standard.

### 3. Plan + confirm
Present: files to add/change, layer by layer; models/DTOs from the API spec; state model (Loading / Empty / Error / Success); navigation; reused components; any proposed deviation with reason and source (e.g. Flutter docs, Android Developers, Apple HIG, Kotlin/Swift/Dart style guides). Wait for approval.

### 4. Data layer
Models matching the API spec exactly (nullability, enums, dates, money as integer minor units or decimal — never float); API client methods; repository/service; error mapping from the spec's error code table to domain errors.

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
