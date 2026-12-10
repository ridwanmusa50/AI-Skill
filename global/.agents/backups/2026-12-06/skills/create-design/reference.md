# create-design reference

## Tool mapping

| Need | Figma | FigCraft |
|---|---|---|
| Read spec + system | `get_metadata`, `get_screenshot`, `search_design_system` | `design_context {scope: "page"}`, `inspect_document`, `screenshot` |
| Frames + sections | `use_figma` (load `figma-use`, `figma-generate-design`) | `create_node {type: "frame" \| "section", children}`; group steps with `batch` |
| Place components | `use_figma` (`importComponentByKeyAsync`, `createInstance`) | `run_command instance.place`, `instance.slotInsert` |
| Variants / overrides | `use_figma` (`setProperties`) | `run_command` overrides/variants commands (`list_commands {filter: "instance"}`) |
| Mark screen sizes | Section names + annotations | `run_command responsive.set {ids, viewport: "mobile" \| "tablet", group}`, `responsive.rule {id, text}` |
| Prototype links | `node.setReactionsAsync([...])` with `ON_CLICK` / `AFTER_TIMEOUT` triggers, `NAVIGATE` / `BACK` / `OVERLAY` actions | `run_command proto.interaction.add` (triggers incl. after delay; navigate, back, `openOverlay`) |
| Flows | Flow starting points | `run_command proto.flow.add` |
| Device | Prototype settings per page (use `None` when frames are already device-sized) | `run_command proto.settings {device: "iPhone 16" \| "Android Compact" \| "Custom size", width, height}` |
| Preview | Present link | `run_command proto.link`, `proto.preview` |
| Screenshot | `get_screenshot` | `screenshot {ids}` |

Discover exact FigCraft parameters with `list_commands {filter}` before calling an unfamiliar command.

## Figma transition names
`PUSH` (direction `LEFT` for forward on iOS), `MOVE_IN` (direction `TOP` for sheets from bottom), `SMART_ANIMATE`, `DISSOLVE`.

## Foldable reference
- Window size classes (Material): Compact < 600 dp, Medium 600–839 dp, Expanded ≥ 840 dp. Galaxy Z Fold open is usually Medium; Pixel Fold open is Expanded.
- Postures: flat (book) and half-opened (tabletop: content top half, controls bottom half). Design tabletop only if the PRD needs it (camera, video, media).
- Hinge: avoid placing buttons, text fields, or key text across the fold line.
