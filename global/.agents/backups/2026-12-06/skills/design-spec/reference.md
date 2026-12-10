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

FigCraft runs many commands in one undo step with `batch` — use it for multi-step builds. Discover exact parameters with `list_commands {filter}` before calling an unfamiliar command.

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

## Where FigCraft designs live

Designs stay **in FigCraft**, not in the code repo. The repo only stores references (in `docs/design-system.md` and `feature.md`).

| Option | How the agent opens it | Reference stored in docs |
|---|---|---|
| **Local FigCraft folder (default)** — e.g. `Documents/FigCraft/<project>/design-system.figcraft`, `.../<feature-slug>.figcraft` | Live app (launcher switch on): `open_file {path}`; headless: set the read/write roots to this folder | File path + page/node id |
| **Team server** (your own `figcraft-server`) | `collab.publish {server}` once; later `collab.files` → `collab.openFile {file}` | Server + file id + **view** link |

- Don't use a public FigCraft server for confidential designs: it's run by someone else and unopened files can expire.
- Never write edit links, owner tokens, or server keys into the repo — they work like passwords.
- Global library: publish the design system file as a library (`library.publish`) and enable it in each feature file (`library.add {path}`), so feature files use the same components and variables.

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

1. Purple-on-white or purple→indigo gradient themes; glow / neon accents; glassmorphism stacks.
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

## Global design system contents

One file (Figma library, or `design-system.figcraft` in the FigCraft folder / team server), pages:

1. **Cover** — app name, version, owner, changelog, tone, anchor colour.
2. **Foundations** — variable collections: `Color` (modes `Light`, `Dark`), `Spacing`, `Radius`, `Elevation`, `Typography` (text styles), icon set. Specimens bound to the variables. Document which faces are brand vs platform.
3. **Components** — default components with state variants: Button (primary/secondary/text/destructive), TextField, Top bar (iOS/Android), Bottom sheet, Dialog (iOS/Android), Snackbar/Toast, List item, Skeleton, Spinner, Progress, Empty state, Error state, Offline banner.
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
| Anchor colour | <brand token name> |
| Code tokens | <path to theme/tokens in code> |

## Screen size classes
<copy of the table from the global file>

## Anti-slop
See the Product anti-slop floor in the design-spec skill reference. Brand tokens win over generic AI aesthetics.

## Changelog
- <yyyy-mm-dd>: <change> (<feature that needed it>)
```
