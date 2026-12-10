---
name: design-spec
description: Creates design specs in Figma or FigCraft (asks which first) at two levels — one global design system shared by every feature (theme colours, typography, spacing, default components, platform rules, screen size classes, product anti-slop / taste floor) and one spec page per feature (flows, state matrix, error handling, loading/empty states, copy) built only from the global system, so editing the source updates every screen that uses it. Use when the user wants a design spec, UI spec, design system, or state spec from a PRD or feature details.
disable-model-invocation: true
---

# design-spec

Two levels of spec, one source of truth each:

| Level | Holds | Lives in |
|---|---|---|
| **Global design system** (one per app) | Theme (colour light/dark, typography, spacing, radius, elevation), default components (buttons, inputs, top bars, dialogs, bottom sheets, snackbars/toasts, loaders/skeletons, empty/error/offline templates), platform rules, screen size classes | Shared library file + `docs/design-system.md` |
| **Feature spec** (one page per feature) | Flow map, state matrix, error table, feature components (built from global), layout per size class, copy deck | Feature design file + `docs/features/<slug>/feature.md` |

Screens (built by `create-design`) use only instances and variables from these two sources, so a change at the source propagates to every screen.

## Rules

- **Ask the design tool first:** Figma or FigCraft. The tool is chosen **per project**, when the global design system is created, because feature files can only use components and variables from a library in the same tool. If `docs/design-system.md` already names a tool, offer it as `(Recommended)`; if the user picks the other one, warn that the global design system must be migrated first and ask before continuing. Record the answer in `feature.md` (`Design tool:`) — later skills read it instead of asking again.
- FigCraft designs live in FigCraft (local FigCraft folder or team server), not in the repo — see [reference.md](reference.md) → "Where FigCraft designs live".
- Check the chosen tool's MCP is connected before any work. If not, give the setup steps from [reference.md](reference.md) and stop.
- Load the tool's skills: Figma → `figma-use` before any `use_figma` call, `figma-generate-library` for tokens/components, `figma-create-new-file` for new files. FigCraft → read [reference.md](reference.md) for the command mapping.
- Never duplicate a token or component that exists in the global system. Feature-specific components that turn out generic are **promoted** to global (ask first).
- No raw hex/px on spec pages — everything is bound to variables/styles.
- Enforce the **Product anti-slop floor** in [reference.md](reference.md). Product screens stay on-brand and calm; do not import landing-page aesthetic kits (Hallmark / taste-skill / designskills style packs) unless the user explicitly asks for a marketing surface.
- Interview one question at a time (AskQuestion in Cursor) with a `(Recommended)` option.
- Nothing is done until the user reviews.

## Workflow

```
- [ ] 1. Ask design tool + check MCP
- [ ] 2. Load PRD, feature.md, docs/design-system.md
- [ ] 3. Global design system: create (if missing) or audit
- [ ] 4. Interview on feature gaps
- [ ] 5. Build the feature spec page
- [ ] 6. Self-check
- [ ] 7. Update docs
- [ ] 8. Review gate
```

### 1. Tool
Ask: Figma or FigCraft. Verify the MCP (Figma: `whoami`; FigCraft: `agent_folders` / `inspect_ui`).

### 2. Context
Read `docs/features/<slug>/feature.md`, `PRD.md`, and `docs/design-system.md` (if present). Also read code tokens (`ThemeData`/`ColorScheme`, Compose theme, `colors.xml`, Swift asset catalog, Tailwind config) to catch code ↔ design mismatches.

### 3. Global design system
- **Missing:** propose creating it now (it must exist before any feature spec). Ask once for **tone** (an extreme that fits the product — not "clean and modern") and **anchor colour** if unknown. Build the sections in [reference.md](reference.md) → "Global design system contents", including the size class table and the on-canvas anti-slop checklist. Create `docs/design-system.md` from the template there.
- **Exists:** audit it against the PRD's needs **and** the Product anti-slop floor; list what's missing or sloppy. Additions go to the global file (with approval), never to the feature page.

### 4. Interview on feature gaps
Ask only what the PRD and global system don't answer:

| Area | Ask about |
|---|---|
| Flow | Entry points, back/cancel behaviour, deep links, exit points |
| Loading | Skeleton vs spinner vs progress, blocking vs inline, timeout threshold |
| Empty | Copy, illustration, CTA |
| Error | Inline vs toast/snackbar vs full-screen vs dialog per error type; retry; offline |
| Success | Confirmation pattern, navigation after success |
| Size classes | Layout changes on small phones, large phones, foldable open (e.g. two-pane), tablets/landscape supported? |
| Platform | iOS vs Android differences beyond the global rules |
| Copy | Voice, languages, max lengths; reject generic empty/error filler |
| Taste | Anything that would break the anti-slop floor for this feature |

### 5. Feature spec page
Page `📐 Spec — <Feature>` in the feature design file, sections top to bottom:
1. **Header** — feature, PRD/ticket link, version, owner, link to the global design system, tone reminder.
2. **Feature components** — component sets built from global components, with `State` variants (`Default`, `Pressed`, `Disabled`, `Loading`, `Error`, `Empty` as applicable) and `Platform=iOS|Android` where behaviour differs. No decorative one-offs.
3. **Flow map** — screen inventory with happy and alternative paths; mark the **one primary job** per screen.
4. **State matrix** — Screen × State (Loading / Empty / Error / Success / Offline) → pattern, component, copy key.
5. **Error handling table** — error type (validation, 4xx, 5xx, timeout, offline, session expired) → UI pattern, message key, retry action, analytics event.
6. **Layout per size class** — per screen: what changes at Small, Large, Fold closed, Fold open (e.g. single column → two-pane, max content width, sticky CTA).
7. **Copy deck** — strings with keys; every empty/error string states the situation and the next action.
8. **Changelog**.

Tag each item with PRD IDs (e.g. `EC-2`).

### 6. Self-check
- Every PRD flow, edge case, and error appears in the flow map, state matrix, or error table.
- All values bound to global variables/styles; every state in the matrix exists as a variant.
- **Anti-slop:** run the Product anti-slop floor + screenshot taste check in [reference.md](reference.md). Fix any **Never** hit before review.

### 7. Update docs
`feature.md`: `Design tool`, design spec link (Figma URL with `node-id`, or FigCraft file path + page/node id), decisions. `docs/design-system.md`: changelog line for any global change.

### 8. Review gate
Share links/paths, screenshots, global changes (if any), and PRD coverage (covered / missing). Wait for approval; iterate.
