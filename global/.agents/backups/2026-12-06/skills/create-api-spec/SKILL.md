---
name: create-api-spec
description: Creates an API spec board for a feature from its screens — in FigJam (Figma) or a FigCraft board, matching the feature's design tool — with endpoints per screen, request/response JSON for success, empty, and every error case, sequence diagrams, and error codes, after comparing with the project's existing API client, models, and response envelope; when no convention exists it proposes a reusable one for future features. Use when the user wants an API contract, response structure, or API spec for a feature or screen.
disable-model-invocation: true
---

# create-api-spec

Design the API contract each screen needs, aligned with existing code, and document it on a **board** (plus a markdown mirror for code and test skills).

## Board tool
Use the `Design tool` in `feature.md`:

| Need | Figma (FigJam) | FigCraft (board) |
|---|---|---|
| Skills / docs | Load `figma-use` + `figma-use-figjam` before `use_figma`; `figma-generate-diagram` before `generate_diagram` | `list_commands {filter: "board"}` for parameters |
| New board | `create_new_file` (FigJam) | `run_command file.newBoard {name}`, `save_file {path: "<FigCraft folder>/<slug>-api.figcraft"}` (same storage as the design files, not the repo) |
| Stickies / shapes | `use_figma` | `board.sticky`, `board.shape`, `board.addConnected` |
| JSON examples | Code block via `use_figma` | `board.codeBlock {language: "json", text}` |
| Sequence diagrams | `generate_diagram` | `board.addConnected` chains + labels (or a Mermaid code block) |
| Read later | `get_figjam` | `inspect_document` |

If the user prefers a different board tool for this feature, ask once and record it in `feature.md` (`API board tool:`).

## Rules

- Inspect the existing code before designing anything. Match the existing envelope, naming, pagination, error, and date/money formats when they are sound.
- If the existing convention is weak or missing, propose a better one with reasons and make it reusable (`docs/api/conventions.md`), but ask before adopting it.
- Every screen state from the design (loading, empty, error variants) must map to a concrete response or failure.
- Nothing is done until the user reviews the board.

## Workflow

```
- [ ] 1. Load feature.md, PRD, screen design
- [ ] 2. Audit existing API layer
- [ ] 3. Draft endpoint list per screen
- [ ] 4. Confirm with user
- [ ] 5. Build FigJam board
- [ ] 6. Write markdown mirror
- [ ] 7. Update feature.md
- [ ] 8. Review gate
```

### 1. Load context
Read `feature.md`, `PRD.md`, and the screen pages (`get_metadata`). List screens × states × data each screen shows or sends.

### 2. Audit existing API layer
Find and read (use codegraph if indexed): HTTP client and interceptors, base response/envelope model, error model and error-code mapping, existing DTOs/models for related domains, pagination, auth headers, and any OpenAPI/Swagger/Postman files. Summarize:

| Convention | Existing | Sound? | Proposal |
|---|---|---|---|
| Envelope | `{ status, data, message }` | ✓ | keep |
| Errors | ... | | |
| Pagination | ... | | |
| Naming (camel/snake) | ... | | |
| Dates / money | ... | | |

### 3. Draft endpoints
For each screen: method, path, purpose, auth, request (headers, params, body), responses (success, empty, each error), idempotency/retry rules, caching. Reuse existing endpoints where possible and say so.

### 4. Confirm
Present the endpoint list and any convention proposals; get approval before building the board.

### 5. Build the board
Board `🔌 API Spec — <Feature>` with sections:
1. **Header** — feature, PRD/design links, version, base URL per environment.
2. **Conventions** — envelope, error format, pagination (link to `docs/api/conventions.md` if created).
3. **Screen → API map** — each screen sticky connected to its endpoints.
4. **Sequence diagrams** — per flow including retry, timeout, and token refresh (`generate_diagram`).
5. **Endpoint cards** — one per endpoint: request + response JSON (code blocks) for success, empty, and each error.
6. **Error code table** — code → HTTP status → meaning → UI behaviour (from design spec error table).
7. **Open questions for backend** — stickies.

### 6. Markdown mirror
Write `docs/features/<slug>/api-spec.md` with the same endpoints and JSON examples so `develop` and `create-unit-test` can read it without the board. The board stays the reviewed source; keep both in sync.

### 7. Update feature.md
Set the "API spec (board)" and "API spec mirror" links; log convention decisions.

### 8. Review gate
Share board link, screenshot, the mirror file, and a coverage table (screen state → response/failure). Wait for approval; iterate.
