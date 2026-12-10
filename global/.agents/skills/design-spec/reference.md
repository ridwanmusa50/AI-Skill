# design-spec reference

## Tool mapping

| Need | Figma | FigCraft |
|---|---|---|
| Check connection | `whoami` | `agent_folders`, `inspect_ui` |
| Read design system | `search_design_system`, `get_libraries`, `get_variable_defs` | `library.list`, `inspect_document`, `design_context {scope: "document"}` |
| Create file | `create_new_file` (load `figma-create-new-file`) | `run_command file.new`, then `save_file {path}` |
| Variables + modes | `use_figma` (load `figma-generate-library`) | `run_command variable.create`, `variable.addMode`, `variable.set`, `variable.bind` |
| Styles | `use_figma` | `run_command style.create`, `style.apply` |
| Components + variants | `use_figma` | `create_node {type: "component"}`, `run_command component.create` |
| Shared library | Publish library in Figma | `run_command library.publish`, `library.add {path}` in feature files |
| Screen size marks | Section names + annotations | `run_command responsive.set {ids, viewport, group}`, `responsive.rule {id, text}` |
| Screenshot | `get_screenshot` | `screenshot {ids}` |
| Link format in docs | File URL with `?node-id=` | File path in the FigCraft folder, or server file id + view link, plus page/node id |
| *Screens:* read spec + system | `get_metadata`, `get_screenshot`, `search_design_system` | `design_context {scope: "page"}`, `inspect_document`, `screenshot` |
| *Screens:* frames + sections | `use_figma` (load `figma-use`, `figma-generate-design`) | `create_node {type: "frame" \| "section", children}`; group steps with `batch` |
| *Screens:* place components | `use_figma` (`importComponentByKeyAsync`, `createInstance`) | `run_command instance.place`, `instance.slotInsert` |
| *Screens:* variants / overrides | `use_figma` (`setProperties`) | `run_command` overrides/variants commands (`list_commands {filter: "instance"}`) |
| *Prototype:* links | `node.setReactionsAsync([...])` with `ON_CLICK` / `AFTER_TIMEOUT` triggers, `NAVIGATE` / `BACK` / `OVERLAY` actions | `run_command proto.interaction.add` (triggers: `onClick`, `mouseDown`/`mouseUp`, after delay; actions: navigate, back, `openOverlay`, `changeTo`, `setVariable`) |
| *Prototype:* flows | Flow starting points | `run_command proto.flow.add` |
| *Prototype:* device | Prototype settings per page (use `None` when frames are already device-sized) | `run_command proto.settings {device: "iPhone 16" \| "Android Compact" \| "Custom size", width, height}` |
| *Prototype:* preview | Present link | `run_command proto.link`, `proto.preview` |
| *Prototype:* library demos | — | Design-system **Playground** page: button press, slider value, field clear, bottom nav (smartAnimate 200 ms). Text overflow sheet: ellipsis / maxLines / wrap |

Rows marked *Screens* and *Prototype* are used by `create-design`; the rest by `design-spec`. FigCraft runs many commands in one undo step with `batch` — use it for multi-step builds. Discover exact parameters with `list_commands {filter}` before calling an unfamiliar command.

**Handoff storyboard** (how product screens are arranged, same idea as a numbered Figma flow file): one activity per section. A cover frame sits on the left (title + one line). The section on the right is named `🔄 N. <Flow>`. Happy-path phones run left to right in click order; variants sit under the step they branch from. `proto.flow.add` starts on the first phone of that section, and that phone’s own button navigates to the next. Other size classes are separate sections below, not mixed into the activity row. Screens are built from library instances (`instance.place`), not redrawn controls: the platform top bar, the bottom nav variant for the active tab, and the field variant that matches the state. If the user supplied an icon, use it. If they did not, use a monochrome Flaticon icon and record its id in the design-system doc. Hide the field component's "Keyboard · …" annotation on product screens. The home indicator / gesture strip uses the same fill as the surface above it (sheet, footer, keyboard, or ground) so edge-to-edge phones do not show a seam.

### Figma transition names
`PUSH` (direction `LEFT` for forward on iOS), `MOVE_IN` (direction `TOP` for sheets from bottom), `SMART_ANIMATE`, `DISSOLVE`.

### Foldable reference
- Window size classes (Material): Compact < 600 dp, Medium 600–839 dp, Expanded ≥ 840 dp. Galaxy Z Fold open is usually Medium; Pixel Fold open is Expanded.
- Postures: flat (book) and half-opened (tabletop: content top half, controls bottom half). Design tabletop only if the PRD needs it (camera, video, media).
- Hinge: avoid placing buttons, text fields, or key text across the fold line.

## FigCraft setup (when the MCP isn't connected)

FigCraft is an open-source, offline Figma alternative (alpha; expect changes).

1. Install from the [FigCraft releases](https://github.com/storytold/figcraft/releases) (Windows `.msi` or portable archive; macOS/Linux packages also there).
2. Pick one way to connect the agent:
   - **Live app (recommended):** in the ArtCraft Launcher, turn on *Settings › AI agents › Let AI agents use Craft apps* for FigCraft, then add the MCP server with `figcraft-cli mcp`.
   - **Headless:** `figcraft-cli mcp --automation-read-root <project> --automation-write-root <project>/design` (both roots are required for headless).
3. Cursor: add to `~/.cursor/mcp.json` (Windows paths with forward slashes):

```json
{
  "mcpServers": {
    "figcraft": {
      "command": "C:/Program Files/FigCraft/figcraft-cli.exe",
      "args": ["mcp", "--automation-read-root", "C:/path/to/project", "--automation-write-root", "C:/path/to/project/design"]
    }
  }
}
```

4. Reload Cursor and retry. Keep the app and CLI on the same version.

## Where designs live

Feature design artifacts (spec + screens from `design-spec` / `create-design`) stay **inside the feature folder** in this project. API boards stay under `api/` (see `create-api-spec`).

```
docs/features/<slug>/                 # brainstorm: feature.md, PRD.md, implementation-plan.md
  design/                             # design-spec + create-design
    <slug>.figcraft                   # FigCraft feature file (spec page + screens)
    # or Figma file URL recorded in feature.md when Design tool is Figma
  api/                                # create-api-spec (board + markdown mirror)
```

| Option | How the agent opens / saves it | Reference stored in docs |
|---|---|---|
| **Feature FigCraft (default)** — `docs/features/<slug>/design/<slug>.figcraft` | Live app: `open_file` / `save_file` to that path; headless: allow that folder in write roots. If write confinement blocks it, copy the `.figcraft` into `design/` with the shell | Path + page/node id in `feature.md` |
| **Feature Figma** | `create_new_file` / existing file; files stay in Figma | Figma URL with `?node-id=` in `feature.md` |
| **Global design system** | Shared library + `docs/design-system.md` (project-level, not under one feature) | Path or URL in `docs/design-system.md` |
| **Team server** (your own `figcraft-server`) | `collab.publish {server}` once; later `collab.files` → `collab.openFile {file}` — still **mirror/copy** the feature file into `docs/features/<slug>/design/` when possible | Server + file id + **view** link in `feature.md` |

- Don't use a public FigCraft server for confidential designs: it's run by someone else and unopened files can expire.
- Never write edit links, owner tokens, or server keys into the repo — they work like passwords.
- Global library: publish the design system file as a library (`library.publish`) and enable it in each feature file (`library.add {path}`), so feature files use the same components and variables.
- Prefer asking the user to allow `docs/features/<slug>/design` (and/or the project root) in FigCraft write folders so saves land there directly.

## Product anti-slop floor

Hard floor for **in-app product UI** (not marketing landing pages). Apply when creating or auditing the global design system and every feature spec / screen. Prefer the project's brand tokens and `AGENTS.md` / existing app screens over any generic "AI SaaS" look.

### Must

1. **Tokens only** — every colour, type style, spacing, radius, and elevation comes from the global variables/styles (or the project's code theme). No freehand hex/px on feature specs or screens.
2. **Brand first** — if the first viewport could belong to another brand after removing the nav/top bar, branding is too weak. Product name / key identity must read clearly on primary screens.
3. **One job per screen** — one primary purpose, one primary CTA. Secondary actions stay visually quieter.
4. **Real states** — loading, empty, error, offline, and success use the global templates with **specific** copy (what happened, what to do next). No "Something went wrong" / "No data" / "Lorem" filler.
5. **Platform honesty** — iOS and Android use their own nav, dialogs, and transient messages from the global platform rules. Don't invent a hybrid chrome.
6. **Density for the job** — banking / payments UIs stay calm and scannable: clear amounts, strong hierarchy, generous touch targets (≥ 44×44 pt/dp). Don't decorate to look "premium."

### Never (unless the existing brand system already uses it)

1. Purple-on-white or purple→indigo gradient themes; glow / neon accents; glassmorphism stacks. One glass element is allowed when the user asks for it, normally the floating bottom bar, over a real background blur. Never glass on cards, dialogs, or lists.
2. Warm cream backgrounds with terracotta accents + default serif "AI premium" pairing; broadsheet / dense newspaper layouts.
3. Inter / Roboto / Arial / system as the **display** face when the brand already has type tokens (body may follow platform defaults where the OS requires it).
4. Rounded-full pill clusters, badge soup, floating promo stickers, fake stats, logo walls, or emoji-as-icon.
5. Cards inside cards; every block wrapped in a shadowed rounded rectangle "because AI does that." Prefer flat structure; use a card only when it groups a real interactive unit.
6. Decorative gradients or abstract blobs as the main visual idea. Imagery shows the product, place, or real empty/error art from the brand set.
7. Eyebrow labels in tracked small caps above every title; middle-dot meta strings; arrows glued onto link text for decoration.
8. Invented metrics, testimonials, or partner logos.

### Direction (when creating the global system)

Ask once for tone if `docs/design-system.md` has none: pick an extreme that fits the product (e.g. utilitarian, calm finance, bold consumer) — **"clean and modern" is not a tone**. Record `Tone` + `Anchor colour` in `docs/design-system.md`. Do not deal random landing-page aesthetics (brutalist / glass dark / mesh gradient kits) onto product flows unless the user explicitly wants a marketing surface.

### Screenshot taste check

Before review, screenshot key frames and fail the check if any **Never** item appears, if hierarchy is unclear at arm's length, or if empty/error copy is generic.

## Primary colour and palette

Run this before building any component. Ask the primary first, then show the palettes, then the user picks.

### Interview

1. AskQuestion: "What is the primary colour?" Options: the hex or brand name the user gives, a colour found in the code theme (`ColorScheme`, Compose theme, Tailwind config, asset catalog), or a suggestion with a one-line reason (`(Recommended)` only when there is no brand).
2. Show 4–5 palettes for that primary (table below). Say which accents were rejected and why.
3. AskQuestion: pick a palette. The user may change one role (for example the neutral tint). Record the primary, the palette, and every role's hex for Light and Dark.

### Roles (every palette defines all of them, in Light and Dark)

| Role | Used for |
|---|---|
| `primary` | The main action, focus ring, selected state, slider fill, toggle on, active tab icon and label |
| `primary-pressed` | Pressed state, 6 lightness points darker (Light) |
| `primary-container` | Soft fill behind the selected tab, selected wheel row, chips; the primary at about 14% over the surface |
| `on-primary` | Text and icons on `primary`: white, or near-black if white fails 4.5:1 |
| `screen` | App screen background (`color/bg/screen`). Behind the top bar and content. |
| `top-bar` | Top navigation fill (`color/bg/top-bar`) |
| `field` | Input field box fill (`color/bg/field`) |
| `dialog` | Dialog, snackbar, and bottom sheet panel (`color/bg/dialog`). Not the page behind it. |
| `scrim` | Dimmed page behind a dialog (`color/bg/scrim`). Never the nav glass. |
| `canvas`, `surface` | Base neutrals. `screen` may alias `canvas`; `field` may alias `surface`. Prefer splitting `dialog` and `top-bar` off pure white (see Background emotion). |
| `text-primary`, `text-muted` | Body text; secondary text. Money always uses `text-primary`. |
| `border` | Resting field and divider rule |
| `secondary` (optional) | One highlight role, such as low stock. Never a second action colour |
| `danger`, `success`, `warning` | Semantic and fixed. Not derived from the primary |
| `nav/glass`, `nav/glass-stroke`, `nav/tab-idle`, `nav/content-idle`, `nav/active-container`, `action-on-dark` | Bottom bar only. Not for dialogs, cards, or fields. |
| `action-container`, `track`, `thumb`, `text/action`, `text/subtle`, `text/disabled` | Soft primary wash, slider, and wheel-row helpers |

### Derivation (reproducible, HSL)

Take the primary as `H, S, L`.

| Palette | How the neutrals and the secondary are made |
|---|---|
| Neutral ink | Neutral grays with a slight green or blue lean. The primary is the only colour. The calmest choice and the safest for money screens. |
| Tonal | Neutrals at the primary's hue, 8–14% saturation, so canvas, border, and text all feel related to it. |
| Analogous | Neutral ink plus a `secondary` at `H+30`, same S and L. |
| Triadic | Neutral ink plus a `secondary` at `H±120`, whichever is not purple. Keep it a fill, not text, when it is under 4.5:1 on the surface. |
| Warm or cool neutral | Neutrals shifted to hue 40 (warm) or 215 (cool), 8–14% saturation. Pick the shift that opposes the primary's temperature. |

### Rules every palette must pass

1. `text-primary` on `canvas` and `surface` is 7:1 or better; `text-muted` is 4.5:1 or better.
2. `on-primary` on `primary` is 4.5:1 or better. `primary` against `surface` is 3:1 or better, because it draws the focus ring and the slider.
3. Dark mode: raise the primary's lightness until it reaches 4.5:1 on the dark surface. Do not reuse the Light value.
4. A `secondary` or accent within 25° of the danger hue is rejected. The complement of a green is a pink-red, so it is rejected for a green primary.
5. No purple, whatever the primary. Skip candidates between hue 255 and 300 and pick the other triadic hue.
6. Money, totals, and amounts always use `text-primary`, never the primary or the secondary.
7. A palette has one action colour. The secondary never fills a button.

### Worked example (Terminal Order, primary `#0F6E56`, hue 165)

| Palette | Canvas | Text | Muted | Border | Secondary |
|---|---|---|---|---|---|
| A Neutral ink | `#F3F4F3` | `#1A1C1A` (15.5:1) | `#3E4743` (8.7:1) | `#D5D8D5` | none |
| B Tonal | `#F4F6F5` | `#161D1B` (15.8:1) | `#3C4946` (8.7:1) | `#D8DEDD` | none |
| C Analogous | `#F3F4F3` | `#1A1C1A` | `#3E4743` | `#D5D8D5` | `#0F566E` (8.2:1 on white) |
| D Triadic | `#F3F4F3` | `#1A1C1A` | `#3E4743` | `#D5D8D5` | `#AE8713` (3.3:1, fill only) |
| E Warm neutral | `#F6F5F3` | `#1C1A17` (15.9:1) | `#4A473F` (8.5:1) | `#DDDAD4` | none |

Shared by all five: `primary` `#0F6E56` (6.2:1 on white), `primary-pressed` `#0B5341`, `primary-container` `#DDEBE7`, `on-primary` `#FFFFFF` (6.2:1), dark `primary` at least `#149272` (4.75:1 on `#121412`). Rejected: the complement, hue 345, because it is 15° from danger red.

**Shipped choice:** **Atlas retail / Kohl dark** — ground `#0E0D11`, surface `#1E1D21`, raised `#27262A`, hairline `#333236`, ink `#F5F4F7`, muted `#CFCDD4`, faint `#95939A`, accent `#059669` / `#34D399`. Glass nav + date wheel structure kept. Dark is Color mode 0.

## Background emotion and surface roles

Flat white everywhere feels calm and empty. Emotion comes from tint + primary, not from more chrome.

### Default (Recommended) — ask once: Dark-first or Light tonal

**Dark-first (Atlas retail / Kohl layers, Recommended for tills):** ground → surface → raised → hairline → ink/muted/faint, one accent. Put Dark at Color collection index 0. Library specimens use Dark.

| Role | Token | Dark treatment (Kohl reference) |
|---|---|---|
| Screen | `color/bg/screen` | Ground `#0E0D11`. |
| Top bar | `color/bg/top-bar` | Ground. Icon keys use raised + hairline. |
| Field | `color/bg/field` | Surface `#1E1D21`, hairline border, radius ~14, height ~52. Label 13 muted; value 16 ink; amounts larger tabular. |
| Dialog | `color/bg/dialog` | Raised `#27262A`, radius ~24. Title ~17 ink; body ~15 muted. Stacked actions. |
| Scrim | `color/bg/scrim` | Black ~85% Dark / ~50% Light. **Not** `nav/glass`. |
| Accent | `color/bg/action` | Brand primary (Terminal Order: emerald `#059669`; never purple). On-accent white. Bright accent on glass nav. |

**Light tonal (alternate, or Recommended for daylight retail):** soft primary-tinted screen and top bar; white fields; stronger wash on dialog.

| Role | Token | Light treatment |
|---|---|---|
| Screen / top bar | `screen` / `top-bar` | Soft primary-tinted canvas (~2–6% chroma). |
| Field | `field` | White / near-white. |
| Dialog | `dialog` | Stronger wash than screen. |

### Alternatives (only if the user rejects both)

| Option | When |
|---|---|
| Dialog-only tint | Screen stays neutral; only dialogs get a wash |
| Warm or cool neutral | Palette E style — pick the shift that opposes the primary's temperature. Skip if it fights a green primary. |
| Pure Neutral ink | All neutrals gray. Safer for money, but ask once: "This will read plain. Prefer Dark-first or tonal?" |

### Hard rules

1. Create the five role tokens **before** drawing components. Bind top bars → `top-bar`, fields → `field`, dialogs/sheets/snackbars → `dialog`, app screens → `screen`.
2. Values may alias (`screen` → `canvas`, `field` → `surface`) until the palette splits them. Components still bind to the **role** name.
3. Never use `color/nav/glass` for dialog, card, field, or top bar.
4. Measure contrast of text on tinted dialog and of labels on translucent active tabs over the real backdrop (including glass over a light page).
5. After binding an alpha token, set the paint opacity to 1 so the token's alpha is not doubled.

## Patterns that must ship with the system

Ship these with the first global library. Do not wait for a feature to invent them.

### Fields
- States: default, focus, filled, error, disabled. Required / optional marker in the label.
- Clear control on the **right** edge, 48 hit target, only when the field has text. Drawn cross, not a letter × if the typeface makes × float.
- Value fills space left of Clear (`sizingH: fill`).
- **Hint** (helper) under the box when the field needs format or optional guidance: Caption / muted, Text Value role `hint` (`feature_hint_*`). Not a second label; omit when the label alone is enough.
- **Soft keyboard type (required):** if the field accepts **numbers only** (amount, price, PIN, quantity, digit codes), the focused state must show / specify the **number** keyboard. Every other text field (name, note, search, address, multiline) shows the **full** keyboard. Specimens: `Keyboard / Number` and `Keyboard / Full` on Inputs, plus field+keyboard examples. Product screens annotate or prototype the matching keyboard on Small.
- Multi-section fields allowed (date as day/month/year, address as prefix + rest). Last section fills; Clear stays right.
- Amount fields: tabular figures; money colour is `text-primary`, never primary green.
- **Number format (Malaysia, required):** every displayed number that is an amount, total, price, cash, change, or other countable quantity uses **Malaysia grouping**: thousand separator `,` and decimal `.` (example `1,355.55`). Do not use European `1.355,55`. PIN, OTP, and pure digit codes never get separators. Tabular figures; align on the decimal for money columns.
- **Money amount entry (2-decimal, required):** amount/price/cash fields use right-to-left fixed 2-decimal entry (cents accumulator), not a free-typed decimal string. Always show exactly 2 fraction digits while editing. Digit appends: `cents = cents * 10 + d`. Backspace: `cents = floor(cents / 10)`. Clear resets to `0.00`. Format the display with Malaysia separators as the integer part grows. Specimen sequence every amount field / playground must honour:

  | Action | Display |
  |---|---|
  | empty / clear | `0.00` |
  | digit `1` | `0.01` |
  | digit `6` | `0.16` |
  | backspace | `0.01` |
  | digit `3` | `0.13` |
  | digit `5` | `1.35` |
  | digits `5`, `5`, `5` | `1,355.55` |

- Multiline: character count; inline limit error.

### Dialogs
- Panel on `color/bg/dialog`. Page behind uses `color/bg/scrim`.
- Actions **stack** full width: primary/destructive on top, Close or Cancel under it (outlined or quieter).
- If there is no Close/Cancel action, put a close icon at the **top right**.
- Common error dialog: title = specific error; body = what was not changed; Try again only when retry can succeed. Password / quota / unreadable backup / Drive → Close only.
- Destructive confirms (void, replace device) write nothing until confirmed.

### Top bar
- Title centred. Back arrow (vector, not the word "Back") in a 48×48 key on the left. Optional icon key on the right (also 48×48).
- Bar fill is `color/bg/top-bar`. Keys may use a quieter fill (e.g. canvas) so they read as controls.

### Bottom navigation (when the product has tabs)
- Floating pill, corner radius up to 250, dark glass fill + light stroke + background blur + soft shadow.
- Idle tabs: gray pill, smaller icon, muted label ≥12.
- Active tab: translucent primary container pill, **larger** icon, primary-coloured icon + label. Contrast of that label on the tinted pill over a light page must be ≥4.5:1 — lighten `action-on-dark` and/or lower the tint opacity until it passes.
- Active pill **moves** to the tapped tab (prototype ~200 ms; reduced motion = cut).
- Hide tabs the role may not use (e.g. cashier without Shop).

### Slider
- Thick pill track; filled portion primary; large white thumb with a light shadow; value above. Min / mid / max / disabled. Never used for exact money entry.

### Date picker
- Wheel (day / month / year) in a dialog. Chosen row on soft primary container, chosen text in primary. Close icon top right; confirm (Done) full-width below. Not a bare calendar grid unless the PRD needs a month overview.

### Selection
- Selected catalog row: primary stroke + quantity badge; ticket line shows qty × unit and line total. Money stays `text-primary`.
- Toggle on uses primary; off/disabled quieter.

### Type
- Text styles use Atlas naming on the Typography page only: `Txt/{Headline|Title|Body|Label|Caption}{S|M|L|XL?}` plus `.Medium` / `.Semibold` / `.Bold`. Screens and Components must not invent sizes.
- **Safe check (required):** every visible UI `TEXT` layer on Components and product screens must have a Typography-page `Txt/*` text style applied (`style.apply` / `styles.text` set). Bare `fontSize` / `fontFamily` without a `Txt/*` style is a fail. After adding or editing layers, scan the changed frames for text with no text style and fix before review. Specimens and keyboards count.
- Autosize numbers live in the **`Type size`** collection: `type/headline-xl|headline-m|title-l|title-m|body-l|label-m|caption` × `min|default|max` and matching `-line`. Under 360 or when a line does not fit → Min. Phones → Default. ≥600 → Max. Never below Min. Loudest figure floor: HeadlineXL Min (32).
- **Text Value** collection holds all UI/design strings. Key shape `feature_role_purpose` (`general_button_cancel`, `dialog_replace_title`, …). Roles: `title`, `message`, `label`, `button`, `hint`, `empty`, `error`, `sample`, `cd`. Prefer `general_*` reuse; no `*_2` clones; `%1$s` / `%1$d` for format args; no leading/trailing spaces. Bind with `variable.bind` field `characters`. **Safe check (required on Components and every product screen):** every visible `TEXT` layer must have `characters` bound to a Text Value key — raw unscoped copy is a fail. Same words → same key. After adding screens, report `text-value: pass` (or the unbound list) before review.

### Library arrangement
- One page per topic; sheets with title + blurb + rows; 160 label column; variants to the right; wrap. Names `Group / Name` must not be substrings of each other when using `select.byName`.

## UI/UX principles

Requirement for the global system, the feature spec, and every screen. Each row is checkable. A fail is fixed before review, or listed with a reason. Accessibility and error prevention win over looks.

| # | Principle | The design must show |
|---|---|---|
| 1 | Visual hierarchy | One primary job and one primary action per screen. The key figure (a total, a balance) is the largest thing on screen. Order of emphasis is size, then weight, then colour. Secondary actions are quieter. |
| 2 | Fitts's law, touch targets | Every tappable target is at least 44×44 (Android 48×48), with at least 8 between neighbours. The primary action sits in the thumb zone at the bottom. Controls the user hits often are bigger. A destructive action is never next to the primary one without distance. |
| 3 | Proximity and alignment | Related things are closer than unrelated things. Spacing comes from the scale. Edges align to one grid. |
| 4 | Consistency | One component for one job, in the same place on every screen: back at the left, the primary action at the bottom. The same word for the same action. |
| 5 | Feedback and system status | Every control has pressed, focus, disabled, and where it waits a loading state. A wait over about a second shows a spinner or progress. Offline is stated. A result is confirmed in place. Motion is 150–300 ms, shows where something went (the active tab slides), and has a reduced-motion version. |
| 6 | Error prevention and recovery | Validate inline as the user types or leaves the field, not after submit. Destructive actions ask first and say what changes. Every error says what happened, what was not changed, and what to do. Offer undo or cancel where an action can be reversed. |
| 7 | Recognition over recall | Options are visible, not remembered. Icons carry a label. The selected item is clear. Disabled controls say why. |
| 8 | Choice and disclosure (Hick) | A screen offers few choices. Rare settings sit behind one more step. A list that can be long is searchable or filtered. |
| 9 | Accessibility | Text contrast is 4.5:1, large text and control edges 3:1, checked against the real backdrop including translucent tints. Meaning is never colour alone: selected is also a shape, size, or weight change. Text scales to 200% without clipping. Every icon has a spoken label. Focus order follows reading order. Body text is 14 or larger, nothing under 12. |
| 10 | Platform conventions (Jakob) | Navigation, back, dialogs, and pickers follow the platform. A custom element earns its place by serving the job, such as the glass bar. |
| 11 | Plain, specific content | Short words. Button labels are verbs. Numbers use tabular figures and align on the decimal. Empty and error states say the situation and the next step. |
| 12 | Forgiveness and flexibility | Clear and cancel are one tap away. Entered data survives an error. Shortcuts exist for repeat work, such as the same price twice. |
| 13 | Layout for size | Small, large, fold, and tablet each have a rule. Text uses its Min or Max size before it wraps badly. Keep key controls off the hinge. |

### How to apply

- **In the system:** each component records which principles it carries (for example the bottom bar: 2, 4, 5, 7, 9). A component that fails one is not added to the library.
- **In the feature spec:** the flow map names the one primary job per screen (principle 1) and the state matrix covers principle 5 and 6.
- **In screens:** run the table per screen at Medium, then spot-check Small and Large. Record `ux: pass` or the fixes made.
- **Evidence:** contrast numbers, target sizes, and a render. Do not claim a pass without them.

## Component library arrangement

One page per topic, then one sheet per group. Do not scatter specimens on the canvas.

- **Sheet:** a frame with a title and a one-line blurb of when the group is used, then full-width rows.
- **Row:** a label column of 160 wide on the left, the variants to its right, wrapping when they do not fit. Use auto layout, so adding a variant needs no manual placing.
- **Order:** Foundations (colour, type, spacing, radius), then Buttons, Fields, Selection and controls, Status, Navigation, Overlays, Catalog and domain rows, then Errors.
- **Names:** `Group / Name` with a state suffix. Names used with search or select must not be a prefix of one another.
- **Type:** only `Txt/*` styles from the Typography page. Autosize via **`Type size`** tokens (`type/headline-xl|…|caption` min/default/max). Copy via **`Text Value`** keys. Under 360 wide, or when a line does not fit, use Min. Phones use Default. Width of 600 and above uses Max. Never smaller than Min. State the floor for the loudest figure (HeadlineXL).

## Component catalog

The global system is incomplete without these. Each has its states, and each is bound to palette tokens only.

| Group | Components and states |
|---|---|
| Buttons | Primary, secondary, text, destructive. Default, pressed, disabled. Radius floor kept. |
| Fields | Text, amount, date, multiline, PIN. Default, focus, filled, error, disabled. Required and optional markers in the label. Optional **hint** under the box. A clear control at the right edge, shown only when the field has text. A multi-section field (for example a date as day, month, year, or an address as prefix and rest) with clear at the right and the last section filling the space. A character count for multiline. **Keyboard specimens:** number-only vs full text; number-only fields must open the number keyboard, else full. **Numbers:** Malaysia `,` / `.` grouping; amount entry is 2-decimal right-entry (`0.00` → … → `1,355.55`). |
| Selection | Toggle on, off, disabled. Slider with minimum, middle, maximum, and disabled, as a pill track with a thumb and the value above it. The slider never sets a value that must be exact, such as a price. Selected item: a framed row with a quantity badge, and the ticket line with its total. |
| Pickers | A wheel date picker in a dialog, with the chosen row on `primary-container`, a close icon at the top right, and a confirm button. |
| Navigation | Bottom bar and top bar as in "Patterns that must ship". Top bar keys are 48×48 (Android minimum). |
| Status | Empty, error, offline, skeleton, spinner, progress. |
| Overlays | Dialog, snackbar, bottom sheet. Dialog buttons stack full width: the action on top, then Close or Cancel. A dialog with neither puts a close icon at the top right. |
| Errors | Inline error message under the field: what happened and what to do, in one sentence. One common error dialog covering a general failure and each specific API error: title is the specific error, body says what was not changed, Try again only when retrying can succeed. |

## Stock-look check

Fail the library if it could be swapped for the default Material or iOS kit with only a colour change. It must have at least these: the palette applied everywhere, the radius rule, a typeface pair that is not the platform default, and one signature component (the bottom bar). Render the sheets side by side and look before review.

## FigCraft CLI notes

When the MCP is not hot-loaded, `figcraft-cli run --in file --out file --in-place script.json` runs a JSON array of `{command, params}`. A failed step rolls the whole script back, so the file stays safe.

- `node.create` and `node.reparent` take a numeric `parent` id, never a name. Create the container first, read its id from the result, then reparent in a second script.
- `select.byName` is a case-insensitive substring match; `component.create` converts the current selection in place.
- `effect.add` takes `{ids, effect: {type, ...}}`. A drop shadow's offset is `offset: {x, y}`; a bar's glass is `backgroundBlur` with a `radius`.
- Variables bind through `{ "$var": "name" }` on `fill` and `stroke` only. Other fields use `variable.bind`.
- Export to look: `figcraft-cli export --page <name> --node <id> --scale 2 -o out.png file`.
- Do not delete a parent that still holds a component set; reparent the set first.

## Global design system contents

One file (Figma library, or `design-system.figcraft` in the FigCraft folder / team server), pages:

1. **Cover** — app name, version, owner, changelog, tone, anchor colour.
2. **Foundations** — variable collections: `Color` (modes `Light`, `Dark`), `Spacing`, `Radius`, `Elevation`, **`Type size`** (autosize number tokens for Txt scales), **`Text Value`** (string keys `feature_role_purpose`), plus named **text styles** on a Typography page (`Txt/*` matrix). Specimens bound to the variables. Document which faces are brand vs platform. Include the five background roles and a Background roles sheet (swatches + small screen specimen).
3. **Components** — the full "Component catalog" and "Patterns that must ship" above, arranged as in "Component library arrangement", each with state variants and bound to the palette role tokens; every text layer uses a Typography-page `Txt/*` style and a Text Value string binding.
4. **Platform rules** — iOS vs Android: navigation, back, dialogs, transient messages, pickers, safe areas, haptics, keyboard.
5. **Screen size classes** — the table below (edit to match your top devices from analytics).
6. **Accessibility** — touch target minimum, contrast, dynamic type / font scale rules.
7. **Anti-slop / taste floor** — short on-canvas checklist mirroring the floor above, so designers and agents see it in the file.

### Default screen size classes

| Size class | iOS frame | Android frame | Window class | Notes |
|---|---|---|---|---|
| Small | iPhone SE 375×667 | 360×640 | Compact | Short height: keyboard overlap, sticky CTA, scroll |
| Medium (baseline) | iPhone 16 393×852 | Android Compact 412×917 | Compact | All states designed here first |
| Large | iPhone 16 Pro Max 440×956 | ≈412×915 tall phone + 1.3× font scale | Compact | Long content, large text |
| Fold closed | — | ≈344×882 (Galaxy Z Fold cover, narrowest) | Compact | Narrow width: truncation, wrapping |
| Fold open | — | ≈690×829 (Galaxy Z Fold inner); ≈841×701 (Pixel Fold inner) | Medium / Expanded | Two-pane or max content width; avoid the hinge |

Sizes are logical points/dp and approximate for foldables — confirm against the target devices.

## `docs/design-system.md` template

```markdown
# Design system

| Field | Value |
|---|---|
| Design tool | Figma / FigCraft |
| File | <Figma URL, or FigCraft path / server file id + view link> |
| Library name | <name> |
| Version | <x.y> |
| Tone | <e.g. calm finance — not "clean and modern"> |
| Primary colour | <hex, chosen by the user before any component was built> |
| Palette | <name of the picked palette, with every role's Light and Dark hex below> |
| Backgrounds | <tonal / dialog-only / warm / neutral — and the five role tokens> |
| Shape | <radius floor and ceiling, for example 8 minimum, pill up to 250> |
| Anchor colour | <brand token name> |
| Code tokens | <path to theme/tokens in code> |

## Colour
<role table: role, token, Light, Dark, contrast. List the palettes that were offered and the ones rejected, with the reason. Include screen, top-bar, field, dialog, scrim, and nav glass tokens.>

## Background emotion
<which treatment shipped and why fields stay white / near-white>

## UI/UX principles
<link or short table of how this system meets the 13 principles; list open fails>

## Component arrangement
<the pages and sheets of the library, and where each group lives>

## Screen size classes
<copy of the table from the global file>

## Anti-slop
See the Product anti-slop floor in the design-spec skill reference. Brand tokens win over generic AI aesthetics.

## Changelog
- <yyyy-mm-dd>: <change> (<feature that needed it>)
```
