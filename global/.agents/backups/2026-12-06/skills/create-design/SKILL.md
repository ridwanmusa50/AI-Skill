---
name: create-design
description: Creates screens for a feature in Figma or FigCraft (whichever the design spec uses) from the global design system and the feature spec page, for small, medium, and large phones plus foldables closed and open, and wires clickable iOS and Android prototypes covering happy path, loading, empty, error, offline, and edge cases — enforcing the product anti-slop / taste floor so screens look on-brand, not generic AI UI. Use when the user wants screens, mockups, UI design, or a prototype built from a design spec or PRD.
disable-model-invocation: true
---

# create-design

Build screens from the global design system + feature spec, at every supported screen size, with iOS and Android prototypes that cover every state.

## Rules

- Use the design tool recorded in `feature.md` (`Design tool:`). If it's missing, run/ask as `design-spec` does — don't guess.
- Figma → load `figma-use` before any `use_figma` call and `figma-generate-design` for screen assembly. FigCraft → see [reference.md](reference.md).
- Use only instances and variables from the global design system and the feature spec. If something is missing, stop and propose adding it there — never hard-code it on a screen.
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
| Small | ✓ | ✓ | Default + longest content + error + keyboard open (forms) |
| Large (+1.3× font) | ✓ | ✓ | Default + longest content |
| Fold closed | — | ✓ | Default + longest content + error |
| Fold open | — | ✓ | All states if the layout changes (e.g. two-pane); otherwise Default + error |

### 3-4. Build screens
- Pages: `📱 iOS — <Feature>` and `🤖 Android — <Feature>`; one **section per size class** (`Medium`, `Small`, `Large`, `Fold closed`, `Fold open`).
- Frame names: `<Screen>/<State>/<Size>` (e.g. `Payment/Error-Timeout/Fold open`).
- Each section: one row per screen, states left to right: Default → Loading → Empty → Error variants → Success.
- Mark sizes for developers: FigCraft `responsive.set` (`mobile` for phones and fold closed, `tablet` for fold open, `group` = screen name) + `responsive.rule` notes; Figma section names + annotations.
- **Composition:** brand/identity readable without the top bar; primary CTA obvious; amounts and key data at the top of the hierarchy; secondary actions quieter. Prefer flat layout over decorative card stacks. Empty/error frames use the spec's real copy and brand empty/error art — never lorem or generic "No data".

**Platform rules** (from the global system):

| Behaviour | iOS | Android |
|---|---|---|
| Top bar | Large/inline title, back chevron | Material top app bar, back arrow |
| Back | Back chevron + edge swipe | Top-bar arrow + system back |
| Dialog | Centered alert | Material dialog |
| Transient message | Banner/toast | Snackbar |
| Pickers | Wheel / inline date picker | Material date/time picker |
| Safe areas | Status bar + home indicator | Status bar + gesture nav bar |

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

Tool commands: Figma `setReactionsAsync` (via `use_figma`); FigCraft `proto.interaction.add`, `proto.flow.add`, `proto.settings` — see [reference.md](reference.md).

### 6. Coverage + taste check
Table: Screen × State × Size → iOS ✓/✗/—, Android ✓/✗, reachable in prototype ✓/✗, PRD IDs. Fix ✗ before review. Screenshot each section.
**Taste:** for Default + Empty + Error on Medium (both platforms), run the screenshot taste check from the design-spec Product anti-slop floor. Fix any **Never** hit (gradients/glow/pill clusters/fake stats/generic copy/off-brand type) before review.

### 7. Update feature.md
Screens + prototype links (per platform, per flow) and decisions.

### 8. Review gate
Share page links/paths, prototype links, screenshots per size class, the coverage table, and a one-line taste result (`anti-slop: pass` or list of fixes applied). Wait for approval. If feedback changes a component or token, change it in the feature spec or global system, not on the screen.
