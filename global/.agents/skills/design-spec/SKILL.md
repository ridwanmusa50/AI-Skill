---
name: design-spec
description: Creates design specs in Figma or FigCraft (asks which first, then the primary colour, a matching palette, and tonal background roles) at two levels — one global design system shared by every feature (palette-bound theme colours, screen/top-bar/field/dialog/scrim tokens, typography, spacing, default components with stacked dialogs and glass bottom nav patterns, platform rules, screen size classes, UI/UX principles, product anti-slop / taste floor) and one spec page per feature (flows, state matrix, error handling, loading/empty states, copy) built only from the global system, so editing the source updates every screen that uses it. Use when the user wants a design spec, UI spec, design system, or state spec from a PRD or feature details.
disable-model-invocation: true
---

# design-spec

Two levels of spec, one source of truth each:

| Level | Holds | Lives in |
|---|---|---|
| **Global design system** (one per app) | Theme (colour light/dark, typography, spacing, radius, elevation), default components (buttons, inputs, top bars, dialogs, bottom sheets, snackbars/toasts, loaders/skeletons, empty/error/offline templates), platform rules, screen size classes | Shared library file + `docs/design-system.md` |
| **Feature spec** (one page per feature) | Flow map, state matrix, error table, feature components (built from global), layout per size class, copy deck | `docs/features/<slug>/design/` (FigCraft/Figma file) + links in `docs/features/<slug>/feature.md` |

Screens (built by `create-design`) use only instances and variables from these two sources, so a change at the source propagates to every screen.

## Rules

- **Ask the design tool first:** Figma or FigCraft. The tool is chosen **per project**, when the global design system is created, because feature files can only use components and variables from a library in the same tool. If `docs/design-system.md` already names a tool, offer it as `(Recommended)`; if the user picks the other one, warn that the global design system must be migrated first and ask before continuing. Record the answer in `feature.md` (`Design tool:`) — later skills read it instead of asking again.
- Feature FigCraft/Figma files live under `docs/features/<slug>/design/` in this project — see [reference.md](reference.md) → "Where designs live". Global library may still be a shared file referenced from `docs/design-system.md`.
- Check the chosen tool's MCP is connected before any work. If not, give the setup steps from [reference.md](reference.md) and stop.
- Load the tool's skills: Figma → `figma-use` before any `use_figma` call, `figma-generate-library` for tokens/components, `figma-create-new-file` for new files. FigCraft → read [reference.md](reference.md) for the command mapping.
- **Primary colour comes first.** Before any component exists, ask the user for the primary colour, then list palettes that suit it (see [reference.md](reference.md) → "Primary colour and palette"). The user picks one. Every component binds only to that palette's tokens plus the fixed semantic colours (danger, success, warning). Changing the primary later means changing variable values, never editing components. Applies to design time; it is not an in-app theme setting unless the PRD says so.
- **UI/UX principles are a requirement, not taste.** Every component, spec page, and screen follows the checklist in [reference.md](reference.md) → "UI/UX principles". Run it before review and report any fail with its fix. When a principle conflicts with looks, accessibility and error prevention win.
- **Shape floor:** ask once for the corner-radius range (Recommended: 8 minimum for buttons, fields, and dialogs; a full pill, up to 250, for a floating bar). Never fall back to square corners without being told.
- **Not a stock kit:** the library must not read as default Material or iOS. Identity comes from the palette, the shape rule, tonal (or otherwise emotional) backgrounds, and one signature component (see the stock-look check in reference.md).
- **Dedicated surface roles.** Screen, top bar, field, dialog, and scrim are separate tokens even when values alias. Bind components to the role token, never to a shared `surface` unless the role is truly generic.
- Never duplicate a token or component that exists in the global system. Feature-specific components that turn out generic are **promoted** to global (ask first).
- No raw hex/px on components or spec pages — everything is bound to variables/styles. After binding alpha tokens, reset paint opacity to 1 so token alpha is not doubled.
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
- **Missing:** propose creating it now (it must exist before any feature spec). Do these in order, one question at a time:
  1. **Primary colour.** Ask for it first (AskQuestion: a hex or brand colour the user gives, a colour found in the code theme, or "suggest one for this product" as `(Recommended)` only when there is no brand). Never build anything before this answer.
  2. **Palette.** Run the derivation in [reference.md](reference.md) → "Primary colour and palette" and show 4–5 palettes for that primary as a table: swatches, hex, and contrast ratios. Reject any accent that fails the rules there and say why. The user picks one and may change one role. Record it.
  3. **Tone** (an extreme that fits the product — not "clean and modern") and **shape** (radius floor and ceiling).
  4. **Background emotion.** Pure white everywhere reads plain. Follow [reference.md](reference.md) → "Background emotion and surface roles". Ask once: **Dark-first (Atlas-like, Recommended for tills)** or **Light tonal**. Create dedicated tokens `color/bg/screen`, `color/bg/top-bar`, `color/bg/field`, `color/bg/dialog`, `color/bg/scrim` before building components. If Dark-first, move Dark to Color collection index 0 and show the library in Dark. Never put `nav/glass` on a dialog.
  Then build the sections in [reference.md](reference.md) → "Global design system contents", with the palette bound to every component, the component catalog, the library arrangement, the size class table, and the on-canvas anti-slop checklist. Create `docs/design-system.md` from the template there. Apply every pattern in [reference.md](reference.md) → "Patterns that must ship with the system".
- **Exists:** audit it against the PRD's needs **and** the Product anti-slop floor; list what's missing or sloppy. Also audit: is a primary and palette recorded; are screen / top-bar / field / dialog / scrim tokens present and bound; does any component use a raw hex instead of a palette token; is the radius floor kept; does the library pass the stock-look check; is the catalog complete; are dialog actions stacked; is clear on the right of fields; does the bottom bar follow the glass pattern if the product has tabs. If no primary is recorded, ask for it before anything else. Additions go to the global file (with approval), never to the feature page.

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
7. **Copy deck** — strings as **Text Value** keys (`feature_role_purpose`, same rules as `docs/design-system.md`); every empty/error string states the situation and the next action. Every visible `TEXT` on Components and screens binds `characters` to a Text Value key (reuse same key for the same words). Typography on screens uses only Typography-page `Txt/*` styles.
8. **Changelog**.

Tag each item with PRD IDs (e.g. `EC-2`).

### 6. Self-check
- Every PRD flow, edge case, and error appears in the flow map, state matrix, or error table.
- All values bound to global variables/styles; every state in the matrix exists as a variant.
- **UX review:** run every row of "UI/UX principles" against each component and each spec section. Compute contrast for text on every fill, including translucent tints over the real backdrop. Record fails and fixes in the docs.
- **Palette audit:** list every fill, stroke, and text colour in the library. Each is a palette token or a semantic colour. Any raw hex is a defect: create the token and bind it.
- **Patterns check:** clear is on the right; dialog actions stack; close icon only when there is no Close/Cancel; top bar title centred with 48 keys; bottom bar glass rules if tabs exist; no `nav/glass` on dialogs; screen/top-bar/field/dialog/scrim tokens bound.
- **Render check:** export every new component and look at it (FigCraft: `export --node`; Figma: `get_screenshot`). Read the image before saying it is done. Check clear controls, long text, selected and disabled states, and that tonal fills are visible (dialog wash stronger than screen).
- **Anti-slop:** run the Product anti-slop floor + screenshot taste check in [reference.md](reference.md). Fix any **Never** hit before review.

### 7. Update docs
Save the feature design file under `docs/features/<slug>/design/` (create the folder if needed). `feature.md`: `Design tool`, design spec link (Figma URL with `node-id`, or `docs/features/<slug>/design/<file>.figcraft` + page/node id), decisions. `docs/design-system.md`: changelog line for any global change.

### 8. Review gate
Share links/paths, screenshots, global changes (if any), and PRD coverage (covered / missing). Wait for approval; iterate.
