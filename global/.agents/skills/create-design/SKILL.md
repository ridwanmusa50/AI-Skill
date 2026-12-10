---
name: create-design
description: Creates screens for a feature in Figma or FigCraft (whichever the design spec uses) from the global design system and the feature spec page, for small, medium, and large phones plus foldables closed and open, and wires clickable iOS and Android prototypes covering happy path, loading, empty, error, offline, and edge cases — enforcing the product anti-slop / taste floor so screens look on-brand, not generic AI UI. Use when the user wants screens, mockups, UI design, or a prototype built from a design spec or PRD.
disable-model-invocation: true
---

# create-design

Build screens from the global design system + feature spec, at every supported screen size, with iOS and Android prototypes that cover every state.

## Rules

- Use the design tool recorded in `feature.md` (`Design tool:`). If it's missing, run/ask as `design-spec` does — don't guess.
- Save screens in the **same feature design file** under `docs/features/<slug>/design/` (create the folder if needed). Do not park screens in a random FigCraft sandbox or a top-level design folder outside the feature. See `design-spec` [reference.md](../design-spec/reference.md) → "Where designs live".
- Figma → load `figma-use` before any `use_figma` call and `figma-generate-design` for screen assembly. FigCraft → see the Tool mapping in the `design-spec` skill's [reference.md](../design-spec/reference.md) (rows marked *Screens* / *Prototype*; foldable reference at the end of that section).
- Use only instances and variables from the global design system and the feature spec. If something is missing, stop and propose adding it there — never hard-code it on a screen.
- **Typography:** apply only text styles from the design-system **Typography** page (`Txt/Headline*|Title*|Body*|Label*|Caption*` including Regular / Medium / Semibold / Bold). No one-off font sizes on screen layers. Prefer the usage map in `docs/design-system.md` (till → `Txt/HeadlineXL.Semibold`, line price → `Txt/TitleL.Semibold`, etc.).
- **Text-style safe check (required before review):** every visible `TEXT` layer you add or touch must have a `Txt/*` style via `style.apply` (not raw fontSize alone). After building a frame, scan it for text with no text style and fix all hits. Report `txt-style: pass` in the coverage check, or list failing layer ids/names.
- **Type size:** when binding or documenting autosize, use the **`Type size`** collection (`type/headline-xl|headline-m|title-l|title-m|body-l|label-m|caption` × `min|default|max` + `-line`). Never revive old `type/figure-*` / `type/meta` names.
- **Copy (hard gate):** every visible string is a **`Text Value`** variable (`feature_role_purpose`). Create the key in Text Value first (or reuse an existing key with the same value — especially `general_*`), then `variable.bind` → `characters`. Never leave screen/product `TEXT` on raw `characters` only. Prefer `general_*` reuse; never `*_2` clones; format args use `%1$s` / `%1$d` (see `docs/design-system.md` Text Value rules). Do not put UI copy only in API docs — strings live in Text Value (and later `strings.xml`). If two layers show the same words, they must share one key.
- **Library playground:** before inventing new interaction patterns on feature screens, mirror the design-system **Playground** page (`Play / Hub` flow). Required behaviours already demoed there: button press colour (`mouseDown`/`mouseUp` → `changeTo` pressed), slider (**`onDrag`/`onClick` on track zones** → `setVariable` + **`navigate`** min/mid/max, smartAnimate ~180 ms), field clear (`setVariable` empty on clear icon; Restore fills again), bottom nav (**transparent hotspots above the instance**, `navigate` + smartAnimate 200 ms — do not rely on taps inside instances alone), **dropdown** (field → open → tap option → `setVariable` payment + navigate filled), **multichoice** (field → checklist → Done → filled summary), **number keyboard** (digits update amount via Malaysia 2-decimal right-entry; backspace removes one digit; the clear icon empties the field), **full keyboard** (letters append into the note; backspace removes the last character). Reuse those triggers/transitions on product screens. Prefer library components `Field / Dropdown *`, `Field / Multichoice *`, and `Field / * hint` over one-off menus.
- **Field hint + keyboard type:** when a field needs format or optional guidance, use a **hint** under the box (`Txt/Caption*`, muted, Text Value `*_hint_*`). Soft keyboard is mandatory on Small forms: **number-only** fields (amount, price, PIN, qty, digit codes) → `Keyboard / Number`; every other text field → `Keyboard / Full`. Annotate or prototype the matching keyboard; do not show a full QWERTY on amount/PIN. On a product screen, hide the component's "Keyboard · …" annotation.
- **Icons:** if the user already gave an icon, use that icon and do not replace it (the field clear icon is Flaticon `delete_1450571`). If no icon was given, pick a monochrome Flaticon icon that matches the control, place it in the library component (so every instance inherits it), and tint it with the text or nav color token. The glyph must keep a **transparent background**: no white or black plate behind it, and the frame that holds it has no fill. Record the Flaticon id in `docs/design-system.md`. Do not draw a rectangle as a stand-in, and do not use a gradient or a photo icon.
- **Field keyboard prototype:** tapping a field `openOverlay`s `Keyboard / Number` (amount, price, PIN, stock) or `Keyboard / Full` (other text), `moveIn` from the bottom. Keys `setVariable` into that field. Backspace deletes the previous character (one cent on a money field). The field's clear icon empties that field. The Next control (full keyboard return, or a Next bar on the number sheet) moves to the next field, swapping keyboard type when the next field needs it, and closes the keyboard on the last field.
- **Malaysia numbers + money entry:** display amounts, totals, prices, cash, change, and countable quantities with Malaysia separators (`,` thousands, `.` decimal — e.g. `1,355.55`). Never European grouping. PIN/OTP/codes: no separators. Amount/price/cash fields use fixed 2-decimal right-entry (cents: `×10 + digit`, backspace `÷10`, clear → `0.00`). Prototype or annotate the sequence `0.00 → 0.01 → 0.16 → 0.01 → 0.13 → 1.35 → 1,355.55`. Tabular figures; money stays `color/text/primary`.
- **Text overflow:** every screen that shows long names, addresses, or ticket lines must include a designed overflow case. Use `textAutoResize: truncate` + `maxLines: 1` for single-line ellipsis (fields, nav labels, ticket names); `maxLines: 2` then ellipsis for dense cards; wrap (`textAutoResize: height`, no max) for body/help. Specimens live on Components → **Sheet / Text overflow**. Never clip mid-glyph without ellipsis.
- Build with auto layout + Fill/Hug + constraints so one component adapts across sizes; don't redraw components per size.
- Every state in the spec's state matrix must exist and be reachable in the prototype.
- Enforce the **Product anti-slop floor** in the `design-spec` skill's [reference.md](../design-spec/reference.md). One primary job + one primary CTA per screen; no badge soup, fake stats, purple/glow "AI SaaS" chrome, or cards-inside-cards. Do not pull landing-page style kits into product flows.
- Nothing is done until the user reviews.

## Workflow

```
- [ ] 1. Load context
- [ ] 2. Confirm screens, states, size classes
- [ ] 3. Build Medium baseline (all states)
- [ ] 4. Build other size classes
- [ ] 5. Wire prototypes
- [ ] 6. Coverage check
- [ ] 7. Update feature.md
- [ ] 8. Review gate
```

### 1. Load context
`feature.md`, `PRD.md`, `docs/design-system.md` (size class table), the feature spec page (state matrix, error table, layout per size class). Ask whether the app supports tablets/landscape if the PRD doesn't say.

### 2. Confirm
Ask which size classes matter **for this feature** (multi-select, from `docs/design-system.md`). Recommend Medium + Small always, and Fold open only when the layout changes there (e.g. two-pane); skip the rest unless the PRD needs them. Then show screens × states × chosen sizes with the coverage policy below and wait for confirmation.

**Coverage policy (default):**

| Size class | iOS | Android | States designed |
|---|---|---|---|
| Medium (baseline) | ✓ | ✓ | All states |
| Small | ✓ | ✓ | Default + longest content + error + keyboard open (forms: number keyboard for number-only fields, else full) |
| Large (+1.3× font) | ✓ | ✓ | Default + longest content |
| Fold closed | — | ✓ | Default + longest content + error |
| Fold open | — | ✓ | All states if the layout changes (e.g. two-pane); otherwise Default + error |

### 3-4. Build screens

**Handoff storyboard** (match a flow file such as Debit Card-i Management: one activity per section, not one gallery of every screen):

- Pages: `📱 iOS — <Feature>` and `🤖 Android — <Feature>`.
- One **activity** = a cover frame on the left (flow title + one-line blurb) and a **section** on the right named `🔄 N. <Flow>` (`✅` only when that flow is the finished home). Sections are real sections, never an auto-layout frame wrapped around the phones.
- Inside the section, each screen is its own phone frame. **Happy path is row 1, left to right, in click order.** Variants of a step (error, empty, loading, filled) sit **under that step**, not in a separate dump of every state.
- Frame names are step labels: `1.0 Shop setup`, `1.0a Shop setup error`, `3.1 Cash received`. Keep the size in the name only on the size-class sections below (`· Small`, `· Fold open`).
- **Prototype:** `proto.flow.add` starts on the first phone of that section (never on the section, the cover, or a page-sized gallery). The primary control on each happy-path frame `navigate`s to the next frame on that row. Back returns to the previous frame. Bottom nav jumps to the section that owns that tab. Set `proto.settings` to the phone’s width and height (`responsive: false`) so device view shows one screen.
- **Other sizes** (`Small`, `Fold open`, …) are their own sections **below** the Medium storyboard, in the same step order. Do not mix sizes into the activity row.
- Build each phone from **library instances**: `Top bar / iOS` or `Top bar / Android`, `Nav / Sell` | `Nav / History` | `Nav / Shop`, the `Field / *` variant that matches the state (hint, amount, PIN, name, error), `Button / *`, dialog, and `Keyboard / Number` | `Keyboard / Full`. Override the instance text and bind it to Text Value. Do not redraw those controls as one-off frames.
- Mark sizes for developers: FigCraft `responsive.set` (`mobile` for phones and fold closed, `tablet` for fold open, `group` = screen name) + `responsive.rule` notes; Figma section names + annotations.
- **Composition:** brand/identity readable without the top bar; primary CTA obvious; amounts and key data at the top of the hierarchy; secondary actions quieter. Prefer flat layout over decorative card stacks. Empty/error frames use the spec's real copy and brand empty/error art — never lorem or generic "No data".

**Platform rules** (from the global system):

| Behaviour | iOS | Android |
|---|---|---|
| Top bar | Large/inline title, back arrow (Flaticon 3114883). Title is absolute and centred on the bar width so it stays on the screen centre when Back or the right action is hidden. | Same layout; Material top app bar |
| Back | Back chevron + edge swipe | Top-bar arrow + system back |
| Dialog | Centered alert | Material dialog |
| Transient message | Banner/toast | Snackbar |
| Pickers | Wheel / inline date picker | Material date/time picker |
| Safe areas | Status bar + home indicator | Status bar + gesture nav bar |

**Edge blend (full screen):** the home indicator / gesture nav strip (and any bottom chrome that is part of the phone edge) uses the **same fill as the surface that sits on top of it** — sheet, footer, keyboard, or screen ground. Do not leave a darker or lighter band under a sheet or a primary button; edge-to-edge devices would show that seam. The bottom nav glass still sits above the strip; when a sheet or footer runs to the bottom, tint the strip to that surface. Status bar stays on the screen ground unless the design intentionally extends a header under it.

Phone chrome follows the Debit Card-i handoff: a dark status bar (time, Dynamic Island, signal, wifi, battery) and a home-indicator pill. `Keyboard / Number` and `Keyboard / Full` are the dark system pad (`#242424` sheet, `#434343` keys, radius 5, letters under the digits, bare comma, centered 0, delete). The number sheet’s Next bar is black, with blue field chevrons on the left and blue Next on the right.

**Size rules:**
- Small: nothing important below the fold without a scroll cue; primary CTA stays visible when the keyboard is open; no clipped text.
- Large / font scale: text wraps (no truncation of key info), touch targets keep spacing, content doesn't stretch awkwardly.
- Fold closed: narrow width — long labels, amounts, and buttons wrap or shrink correctly.
- Fold open: use the spec's layout (two-pane list-detail, or single column with max content width ~600 dp centered); dialogs/bottom sheets keep max width; nothing interactive or critical across the hinge; images keep aspect ratio.
- Fold/unfold continuity: the same screen and state continue after folding/unfolding (no reset, scroll and input kept). Add a note frame showing this per key screen.

### 5. Wire prototypes
Flows (starting points): `iOS — Happy path`, `iOS — Errors`, `Android — Happy path`, `Android — Errors`, `Android — Foldable` (fold open happy path + continuity), plus `Happy path` per extra size class if the user wants.

| Interaction | iOS | Android |
|---|---|---|
| Push to next screen | Push from right | Smart animate / dissolve (fade-through) |
| Back | Back navigation | Back action on arrow (system back) |
| Modal / bottom sheet | Move in from bottom | Move in from bottom |
| Loading → result | After delay ~1500 ms → Success | same |
| Simulate failure | "Simulate error" hotspot → Error frame | same |
| Retry | Error CTA → Loading | same |
| Fold continuity | — | "Unfold" hotspot: Fold closed frame → same state on Fold open frame |
| Button press feedback | Pressed colour while held (`mouseDown`/`mouseUp` or pressed variant) | same |
| Slider / stepper | Value text bound to Text Value; update on drag/tap | same |
| Field clear | Clear icon → empty string variable; field stays focused | same |
| Soft keyboard | Focus number-only field → number keyboard; else full keyboard (match Inputs / Playground specimens) | same (`inputType` / IME) |
| Money amount entry | Digits shift in from the right (2 dp); backspace shifts out; display Malaysia `1,355.55` | same (cents accumulator + `ms-MY` / en-MY grouping) |
| Field hint | Helper under box when format/optional guidance is needed | same |
| Bottom nav | Tab `changeTo` + **smartAnimate 200 ms** (reduced motion: instant) | same |
| Long copy | Ellipsis / maxLines specimens reachable or annotated per screen | same |

Tool commands: Figma `setReactionsAsync` (via `use_figma`); FigCraft `proto.interaction.add` (`onClick`, `mouseDown`/`mouseUp`, `setVariable`, `changeTo`, `navigate`), `proto.flow.add`, `proto.settings` — see [reference.md](../design-spec/reference.md). Match the Terminal Order **Playground** page when the control already exists there.

### 6. Coverage + UX + taste check

**UX:** every screen follows the "UI/UX principles" table in the `design-spec` skill's [reference.md](../design-spec/reference.md). Check one primary job and action, target sizes, thumb-zone placement of the primary action, contrast on the real backdrop, meaning not by colour alone, inline error recovery, and the feedback states. Report `ux: pass` or the fixes made. A fail is fixed before review.

**Text styles:** scan every new/edited frame for `TEXT` without a `Txt/*` style. Report `txt-style: pass` or failing `id/name` list; fix before review.

**Text Value:** scan every new/edited frame for `TEXT` whose `characters` is not bound to a Text Value variable. Report `text-value: pass` or failing `id/name/characters` list; create/reuse keys and `variable.bind` before review. Same visible string → same key.

Table: Screen × State × Size → iOS ✓/✗/—, Android ✓/✗, reachable in prototype ✓/✗, PRD IDs. Fix ✗ before review. Screenshot each section.
**Taste:** for Default + Empty + Error on Medium (both platforms), run the screenshot taste check from the design-spec Product anti-slop floor. Fix any **Never** hit (gradients/glow/pill clusters/fake stats/generic copy/off-brand type) before review.

### 7. Update feature.md
Point "Screens + prototypes" at `docs/features/<slug>/design/` (FigCraft path + page/node, or Figma URL). Record per-platform / per-flow links and decisions. Keep `feature.md` at the feature root — not under `design/`.

### 8. Review gate
Share page links/paths under `docs/features/<slug>/design/`, prototype links, screenshots per size class, the coverage table, and a one-line taste result (`anti-slop: pass` or list of fixes applied). Wait for approval. If feedback changes a component or token, change it in the feature spec or global system, not on the screen.
