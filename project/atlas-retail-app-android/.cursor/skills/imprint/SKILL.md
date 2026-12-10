---
name: imprint
description: After building any Android UI (XML layout, Fragment, or custom view), extract visual patterns from design tokens and save them to .cursor/ui-registry.md so every future component matches BMMB styling.
---

UI consistency in this project does not happen by accident. Every AI session starts without memory of what was built before. This skill captures Android UI patterns from design tokens and existing layouts so future sessions match.

**This is an Android/XML project — not web.** Extract `@color/`, `@dimen/`, `@style/`, and drawable references — not Tailwind classes.

Run after building any UI component. Read `.cursor/ui-registry.md` before building any new UI.

---

## How to Invoke

After building any UI component:

```
/imprint
```

Target a specific file:

```
/imprint retail/src/main/res/layout/fragment_duitnow_qr.xml
```

Audit existing UI for inconsistencies:

```
/imprint audit
```

If no filepath is given, capture from files created or modified in the current session.

**Run `/imprint audit` once** before establishing the registry on a project where UI was not tracked from the start.

---

## Step 0 — Read Design System Sources First

Before extracting from a single layout, know the canonical token sources:

| Source | Path |
|--------|------|
| Design token JSON | `core/ui/themes/DesignTokens.json`, `premiumTokens.json` |
| Generated colors | `core/ui/src/main/res/values/generated_colors.xml` |
| Generated dimens | `core/ui/src/main/res/values/generated_dimens.xml` |
| Generated typography | `core/ui/src/main/res/values/generated_typography.xml` |
| Generated themes | `core/ui/src/main/res/values/generated_themes.xml` |
| Shared layouts | `core/ui/src/main/res/layout/` |
| Shared drawables | `core/ui/src/main/res/drawable/` (`bbmb_primary_button_*`, `bg_input.xml`, etc.) |
| Shared custom views | `core/ui/src/main/java/com/backbase/retail/core/ui/custom/` |

**Rule:** Never hardcode hex colors or raw dp values when a token exists. Flag violations during audit.

---

## Step 1 — Find What Was Just Built

If a filepath was provided — read that file and its linked resources (styles, drawables).

If no filepath — identify recently created or modified files in:

- `retail/src/main/res/layout/`
- `dashboard-journey/src/main/res/layout/` (prefix: `bb_dashboard_journey_*`)
- `<journey-module>/src/main/res/layout/`
- `core/ui/src/main/res/layout/` (shared components only)

If unclear, ask:

```
Which layout or Fragment should I capture patterns from?
```

---

## Step 2 — Extract What Matters for Consistency

Read the layout XML, linked styles, and drawables. Extract only visual consistency properties.

**Extract these:**

| Property | What to capture |
|----------|-----------------|
| Background | `@color/surfacePrimary`, `@drawable/bg_*` |
| Text — primary | `@color/textDefault`, `@style/` text appearance |
| Text — secondary | `@color/textSupport` |
| Text — disabled | `@color/textDisabled` |
| Typography | `@style/` from `generated_typography.xml` |
| Spacing / padding | `@dimen/` from `generated_dimens.xml` |
| Corner radius | `@dimen/` or shape drawable `corners` |
| Borders | `@color/inputBorder`, `@color/separator` |
| Buttons | `@drawable/bbmb_primary_button_*`, `@drawable/bbmb_secondary_button_*` |
| Input fields | `core/ui/layout_input.xml` pattern, `@drawable/bg_input.xml` |
| Cards / surfaces | `@color/surfacePrimary`, `@color/surfaceSecondary` |
| Shimmer / loading | `@color/shimmer`, `shimmer_*` layouts |
| Accent / brand | `@color/accent`, `@color/primary` |
| Font family | Open Sans from `core/ui/src/main/res/font/` |

**Do not extract:**

- `layout_width` / `layout_height` (context-dependent)
- Constraint chains and positioning (structural)
- Animation durations (unless a deliberate pattern)
- Flavor-specific overrides

**Flag as issues:**

- Hardcoded `#RRGGBB` in layouts
- Raw `android:textSize="14sp"` instead of `@style/`
- Raw `android:padding="16dp"` instead of `@dimen/`
- Duplicate drawables that already exist in `:core:ui`

---

## Step 3 — Write to `.cursor/ui-registry.md`

Save to **`.cursor/ui-registry.md`** (not project root). Create if missing.

Append new entries. Update existing entries for the same component type — do not duplicate.

### Entry format

```markdown
### [Component Name — e.g. Primary Button, Input Field, Dashboard Card]

File: [filepath]
Last updated: [date]

| Property         | Resource                          |
| ---------------- | --------------------------------- |
| Background       | @color/surfacePrimary             |
| Border           | @color/separator                  |
| Corner radius    | @dimen/[name]                     |
| Text — primary   | @color/textDefault                |
| Text — secondary | @color/textSupport                |
| Typography       | @style/[name]                     |
| Spacing          | @dimen/[name]                     |
| Button primary   | @drawable/bbmb_primary_button_*   |
| Button secondary | @drawable/bbmb_secondary_button_* |
| Input pattern    | core/ui/layout_input.xml          |
| Accent           | @color/accent                     |

**Pattern notes:**
[Why this pattern, what to match, allowed variations]
```

---

## Step 4 — Confirm What Was Captured

```
Imprinted [Component Name] → .cursor/ui-registry.md

Captured:
- Background: @color/surfacePrimary
- Text: @color/textDefault / @color/textSupport
- Button: @drawable/bbmb_primary_button_*
- Input: core/ui/layout_input.xml pattern

Any future component of this type should match these patterns.
```

Flag inconsistencies:

```
Note: [layout file] uses hardcoded #FFFFFF — should use @color/textDefault
```

---

## How the Registry Gets Used

At the start of any UI session:

1. Read `.cursor/ui-registry.md`
2. Read `core/ui/src/main/res/values/generated_*.xml` for token reference
3. Check `:core:ui` for existing shared layouts before creating new ones
4. Match naming: `fragment_*`, `bb_dashboard_journey_*`, `bottom_sheet_*`, `shimmer_*`

---

## Audit Mode — /imprint audit

### Step 0 — Read existing registry (mandatory)

**Always read `.cursor/ui-registry.md` first** before scanning or reporting.

- Use the **Design System Sources**, **Baseline**, and **Component Patterns** sections as the current canonical standard.
- Use **Components to Fix** as the existing backlog — append new issues, remove items when fixed.
- Use **Audit Log** to record the new audit date and scope.
- **Never recreate** the registry from scratch if the file exists — merge and update.

If `.cursor/ui-registry.md` does not exist, run a full audit and create it (see Step 4).

### Step 1 — Scan UI files (delegate to a subagent)

**Delegate the scan to an `explore` subagent** (thoroughness: "very thorough") so
the layout crawl doesn't fill the main context. The prompt must list the folders
to scan, the token sources from Step 0 as the standard, and require this return
format only: `file:line — hardcoded value — recommended token`, grouped by
property (corner radius, colors, text styles, spacing, buttons). Folders:

- `retail/src/main/res/layout/`
- `dashboard-journey/src/main/res/layout/`
- `core/ui/src/main/res/layout/`
- Other `*-journey` modules

The main agent then compares the subagent's findings against the existing registry
baseline — report **new** conflicts and **resolved** backlog items. (If subagents
are unavailable, scan directly but read only layout XML, not Kotlin.)

### Step 2 — Identify conflicts

Report per property:

```
## UI Consistency Audit

### Conflicts found

**Corner radius**
- [list variants and files]

**Background colors**
- [list @color/ usage vs hardcoded hex]

**Text styles**
- [list @style/ vs raw textSize/textColor]

**Spacing**
- [list @dimen/ vs raw dp values]

**Button styles**
- [list drawable/style variants]

### Hardcoded values found
[file:line — value — recommended token replacement]

### Recommended baseline
[canonical pattern per property from DesignTokens + majority usage]
```

### Step 3 — Wait for confirmation

Do not fix layout files until developer confirms. **Registry updates** may be drafted after the audit report; on explicit confirmation (or when the user asks to update the registry), write to `.cursor/ui-registry.md`.

### Step 4 — Update `.cursor/ui-registry.md`

Merge into the existing file:
- Update **Baseline** / **Component Patterns** if the canonical pattern changed
- Append or update component entries (same component type → update, not duplicate)
- Append to **Components to Fix** backlog
- Add a row to **Audit Log** with date and scope

### Step 5 — List components to fix

```
## Components to fix
- [file] — [issue] → [correct token/resource]
```

---

## The Rule

Build a layout. Run `/imprint`. Move on. Every time.

Consistency is a habit, not a feature.
