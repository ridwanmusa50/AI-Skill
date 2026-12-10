---
name: ATLASX-style API board
overview: "Rebuild the Terminal Order FigCraft data-contract board to match the ATLASX Technical pattern: real phone screens on the left, full request/response (or Success/Empty/Error) code blocks on the right, and labeled trigger connectors — then sync the markdown mirror and tighten the create-api-spec skill so future boards follow this layout."
todos:
  - id: clear-rebuild
    content: Clear terminal-order-api.figcraft and lay out header + ATLASX column grid
    status: completed
  - id: export-phones
    content: Export Android storyboard phone PNGs and place them in screen rows
    status: completed
  - id: contract-blocks
    content: Add enter/submit code blocks + labeled connectors per screen from data-contract.md
    status: completed
  - id: sync-docs-skill
    content: Sync data-contract.md samples; update create-api-spec skill board layout; update feature.md
    status: completed
  - id: review-gate
    content: Screenshot key rows and stop for user approval
    status: completed
isProject: false
---

# Rebuild API board to ATLASX Technical layout

## What ATLASX does (reference)

Linked node [`8398:12666`](https://www.figma.com/board/gk9POHQSMeuZjXWYqc1a0E/ATLASX-Technical?node-id=8398-12666) is a large cream canvas. The useful pattern (e.g. Personal Info cluster `6713:8591` + `6713:8931`) is:

- **Phone screen on the left** (full UI frame)
- **Large JSON code blocks on the right** headed `API: METHOD url…` with full Request + Response bodies (and notes)
- **Labeled connectors** for triggers: `Enter this screen`, `Click button continue`, `Used at`, `After success…`
- **Vertical screen chain** down the left column as the user progresses

Our current [`design/terminal-order-api.figcraft`](design/terminal-order-api.figcraft) is an overview of stickies/shapes — useful as a map, not as a screen-level contract like ATLASX.

## Approach

Rebuild **in place** on [`design/terminal-order-api.figcraft`](design/terminal-order-api.figcraft) (FigCraft board). Clear the current overview and replace it with ATLASX-style columns. Keep local-first semantics from [`docs/features/terminal-order/data-contract.md`](docs/features/terminal-order/data-contract.md) (repository ops + Drive/Worker); do not invent a hosted backend.

Because a FigCraft **board** cannot host live instances from the design file, each screen will be a **exported PNG** of the Android storyboard phone from [`design/terminal-order-design-system.figcraft`](design/terminal-order-design-system.figcraft), placed via `file.placeImage`, at ~393px-wide phone proportion.

```mermaid
flowchart LR
  subgraph col [Per screen row]
    Phone[Phone PNG from design]
    EnterBlock[Enter / load contract code block]
    SubmitBlock[Continue / submit contract code block]
  end
  Phone -->|"Enter this screen"| EnterBlock
  Phone -->|"Click continue / Pay / Void"| SubmitBlock
```

## Board layout (top to bottom)

1. **Header strip** — title, version, link to design + `data-contract.md`, conventions one-liner (Result = Success|Empty|Error; money = Long minor units).
2. **Per-screen rows** (Android Medium storyboard; same contract for iOS):
   - `1.0` / `1.0a` Setup — `saveSetup` success + validation errors
   - `2.0` / `2.0a` / `2.0b` Unlock — `unlock` Owner|Cashier + WrongPin + Lockout
   - `3.0` / `3.0a` / `3.0b` Sell — `listVisible` + `addOne` (Empty / Oversell)
   - `3.1` / `3.1a` Cash — `pay` ShortCash vs proceed
   - `3.2` Receipt — `pay` Success + `buildPdf`
   - `4.0` / `4.0a` / `4.0b` History — list / Empty / `void`
   - `5.0` / `5.0a` Product — `save` / validation
3. **Each row:** phone PNG left; code block(s) right:
   - Local: `Op: Repository.method(...)` + Success / Empty / Error JSON samples
   - Where live applies (pay, void, product save): second block `Worker: METHOD /v1/...` with full request/response from the contract
4. **Connectors** with ATLASX-style labels (`Enter this screen`, `Click Continue`, `Click Pay`, `Confirm Void`, `After success…`).
5. **Footer strip** — Backup / Drive / Live setting ops (no phone if no storyboard yet) as code blocks only; open questions stickies.
6. **Error table** kept once at the bottom (not duplicated per row).

## Markdown + skill sync

- Expand [`data-contract.md`](docs/features/terminal-order/data-contract.md) so each storyboard screen has the same enter/submit JSON samples as the board (board and mirror stay in sync).
- Update [`~/.agents/skills/create-api-spec/SKILL.md`](C:\Users\ridwa\.agents\skills\create-api-spec\SKILL.md) §5 board layout to require this ATLASX pattern (screen column + full contract code blocks + labeled trigger connectors), not overview stickies alone.
- Update [`feature.md`](docs/features/terminal-order/feature.md) decision log.

## Out of scope

- Moving the contract onto a design page instead of a board
- FigJam rewrite
- Changing repository/Worker semantics already approved in the data contract

## Review gate

Screenshot of one full row (e.g. Sell/Cash/Pay) + board path; wait for your approval before calling create-api-spec done.