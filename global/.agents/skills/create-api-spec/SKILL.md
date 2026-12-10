---
name: create-api-spec
description: Creates an API / data-contract spec for a feature from its screens — always on a visual board (FigCraft board or FigJam; the user must choose), a markdown mirror, and a JSON catalog (docs/api/conventions.json plus docs/features/<slug>/api/catalog.json) that later skills read instead of scanning the project. First reads that catalog, then discovers structure (sample spec → project code → design link) only when the catalog has no match. Drafts endpoints or local ops with screen-matched samples, pagination for lists, and HTTP status–named errors. Use when the user wants an API contract, response structure, data contract, or API spec for a feature or screen.
disable-model-invocation: true
---

# create-api-spec

Design the contract each screen needs (HTTP endpoints **or** local repository operations when the product is local-first), aligned with an approved structure source, and document it on a **visual board that includes the screen flow**, a markdown mirror, and a **JSON catalog** later skills read instead of scanning clients.

## Structure discovery — ask before inventing

**Do not invent an envelope until this ladder finishes.** Read the catalog first. Ask the user only for the steps you still need; stop at the first yes that yields usable structure.

### Step 0 — Catalog already in this project?

Read `docs/api/conventions.json` and the `operations` ids and paths in every `docs/features/*/api/catalog.json`. Do **not** open API clients, models, or the whole repo for this step.

| Found | Action |
|---|---|
| `conventions.json` exists | That file is the structure source. Reuse an operation when the same `path` or `op` already exists in a catalog (say which feature). Ask before changing conventions. Skip Steps A–C. |
| Catalogs exist, conventions file missing | Reconstruct conventions from those catalogs, show them, and write `docs/api/conventions.json` only after the user agrees. Skip Steps A–C. |
| Neither file exists | Go to Step A. |

### Step A — Sample from another screen / feature?

Ask:

> Do you already have a **sample API spec** (or response JSON) from another screen or feature I should follow? If yes, paste it or point to the file/board.

| Answer | Action |
|---|---|
| Yes + sample | Treat that envelope, naming, money shape, pagination, and error style as the **source of truth**. Mirror it for this feature. Only ask before changing it. |
| No | Go to Step B. |

### Step B — Existing code in this project?

Ask:

> Should I **inspect this project's API client / models / OpenAPI** (or Room repos if local-first) for the structure to follow?

| Answer | Action |
|---|---|
| Yes | One-time import only. Audit code (codegraph if indexed): envelope, errors, pagination, money/dates, auth. Match what is sound; propose changes only if weak — ask before adopting. On approval, write `docs/api/conventions.json`. This does **not** run again once that file exists. |
| No / nothing useful found | Go to Step C. |

### Step C — Design link to derive a new structure?

Ask:

> Paste a **Figma or FigCraft** link (file + node if possible) for the screens. I will derive fields from the UI and propose a **new** HTTP structure using the defaults below — then confirm with you before building the board.

| Answer | Action |
|---|---|
| Yes + link | Read screens; propose endpoints + JSON using **Default new HTTP structure**; wait for approval. |
| Local-first product (no hosted API) | Skip inventing `{ message, data }`. Use repository ops + `Success` / `Empty` / `Error(code)` (see Local-first). Still use design screens for field coverage. |
| Still no sample, code, or design | Stop and ask for at least one of the three. Do not guess a full API. |

Record in `feature.md` decisions log: which step supplied the structure (`catalog` · `sample` · `project code` · `derived from design` · `local-first`).

## Board tool — user must choose

**Do not assume the board tool from `feature.md` Design tool alone.** Before building any board, ask once (can be in the same confirm message as conventions):

> API / data-contract board: **FigCraft board** or **FigJam**? (Recommended: same family as this feature's design files — FigCraft board if Design tool is FigCraft, FigJam if Figma.)

Record the answer in `feature.md` as `API board tool: FigCraft | FigJam`.

| Need | FigJam (Figma) | FigCraft (board) |
|---|---|---|
| Skills / docs | Load `figma-use` + `figma-use-figjam` before `use_figma`; `figma-generate-diagram` before `generate_diagram` | `list_commands {filter: "board"}` for parameters |
| New board | `create_new_file` (FigJam) | `run_command file.newBoard {name}`, then save under **this feature's** `docs/features/<slug>/api/` (see Project storage) |
| Stickies / shapes | `use_figma` | `board.sticky`, `board.shape`, `board.addConnected` |
| JSON / contract examples | Code block via `use_figma` | `board.codeBlock {language: "json", text}` |
| Sequence / screen-flow diagrams | `generate_diagram` | `board.addConnected` chains + labels (or a Mermaid code block) |
| Read later | `get_figjam` | `inspect_document` |

The board is **required** for review (not markdown-only). Markdown is the develop/test mirror; the board is what the user reviews for screen flow ↔ contract coverage.

## Project storage — feature folder layout

**Do not** save the FigCraft board, phone PNGs, or API-spec markdown into an unrelated project folder (e.g. another product's FigCraft design directory, Terminal Order, a top-level `apiSpec/`, or a default write sandbox that is not this feature).

Feature artifacts share one tree (brainstorm owns the root; this skill owns `api/`):

```
docs/api/conventions.json             # THIS skill — project rules, written once, then only when the user changes them
docs/features/<slug>/                 # brainstorm: feature.md, PRD.md, implementation-plan.md
  design/                             # design-spec + create-design (not this skill)
  api/                                # THIS skill
    <slug>-api.figcraft               # FigCraft board (required when board tool is FigCraft)
    api-spec.md                       # markdown mirror (or data-contract.md if local-first) — full samples for review
    catalog.json                      # machine index — what develop / later specs read
    assets/                           # optional exported phone PNGs used on the board
```

Rules:
- Create `docs/features/<slug>/api/` if it does not exist. Never invent a parallel `apiSpec/` at project root.
- `<slug>` matches `feature.md` / brainstorm. Work only in the repo the feature belongs to.
- Keep updating `docs/features/<slug>/feature.md` (feature root) — do **not** create a second `feature.md` under `api/`.
- FigJam boards stay in Figma; still write the markdown mirror under `docs/features/<slug>/api/` and link both board + mirror from `feature.md`.
- If FigCraft `agent_folders` / write confinement refuses `docs/features/<slug>/api/`, save only as a temporary step if unavoidable, then **move** the `.figcraft` (and assets) into that `api/` folder with the shell and record that path in `feature.md`. Prefer asking the user to allow `docs/features/<slug>/api` (and/or the project root) in FigCraft write folders so future saves go there directly.
- **Move an existing board in the same turn as the catalog.** Before marking `board` pending, search for this feature's `.figcraft` (feature `api/` folder, `design/`, and any other FigCraft write folder such as another product's `design/`). If it exists outside `docs/features/<slug>/api/<slug>-api.figcraft`, move it there and set `catalog.json` `board` plus the `feature.md` "API spec (board)" link to that path. Choosing FigCraft vs FigJam is required before **creating** a new board. It does not allow leaving an existing board in another folder.
- Never leave the reviewed board only in another product's folder.

## API catalog

The catalog is the approved contract in a form later skills can load without scanning the project or re-reading every sample. The board and the markdown mirror stay the review copies (full JSON samples live there). `catalog.json` stores ids, paths, types, and status codes only.

**Code never updates the catalog.** A client, model, or use case change during `develop` is checked against the catalog. If they disagree, fix the code, or come back to this skill and change the spec on purpose. Do not rewrite `catalog.json` or `conventions.json` from source.

### conventions.json

Create `docs/api/conventions.json` the first time a structure source is approved. Later features read it in Step 0 and do not scan clients to rediscover it. Change it only when the user explicitly changes project rules, and say so in `feature.md`.

```json
{
  "version": 1,
  "source": "catalog | sample | project-code | derived-from-design | local-first",
  "naming": "camelCase",
  "envelope": "message+data",
  "dates": "iso8601-utc-z",
  "money": { "lte2dp": "integer-minor", "gte3dp": "string" },
  "pagination": {
    "data": "array",
    "links": ["first", "last", "prev", "next"],
    "meta": ["total", "count", "per_page", "current_page", "total_page"]
  },
  "errors": { "body": "message+errors" },
  "detailId": "id"
}
```

`source` records which discovery step produced the file. Local-first projects use `"envelope": "Success|Empty|Error"` and omit HTTP pagination when there is no list API.

### catalog.json

Write `docs/features/<slug>/api/catalog.json` in the same turn as the mirror. One record per operation. Reuse `id` / `path` / `op` from another feature's catalog when the contract is the same — point at it in `reuses` instead of copying a second definition.

```json
{
  "version": 1,
  "feature": "<slug>",
  "kind": "http",
  "conventions": "docs/api/conventions.json",
  "mirror": "docs/features/<slug>/api/api-spec.md",
  "board": "docs/features/<slug>/api/<slug>-api.figcraft",
  "types": {
    "Money": { "amount": "int", "currency": "string" },
    "Payment": { "id": "string", "amount": "Money", "paidAt": "dateTime" }
  },
  "operations": [
    {
      "id": "listPayments",
      "method": "GET",
      "path": "/v1/zakat/payments",
      "auth": "bearer",
      "query": ["page", "per_page"],
      "success": { "status": 200, "data": "Payment[]", "pagination": true },
      "empty": { "status": 200, "data": "Payment[]" },
      "errors": [401, 429],
      "screens": ["History — enter"]
    }
  ]
}
```

Local-first: `"kind": "local"`, mirror path `data-contract.md`, and operations use `"op": "SaleRepository.pay"` with `"success": "Success"`, `"empty": "Empty"`, `"errors": ["INSUFFICIENT_FUNDS"]` — no `method` / `path`. A screen that both stores locally and calls the network gets two operations.

Type shorthand: `string`, `int`, `bool`, `date`, `dateTime`, `TypeName`, `TypeName[]`, `TypeName?` for nullable. Put nested objects in `types`, not inline. Do not paste sample payloads, UI copy, or pagination link URLs into the catalog — those stay in the mirror.

### Who reads it

| Skill | Read | Do not |
|---|---|---|
| This skill, next feature | `conventions.json` + other catalogs' ids and paths | Re-scan clients when Step 0 hit |
| `develop` | This feature's `catalog.json` + `conventions.json` | Update either file from code |
| `create-unit-test` | `catalog.json` for the case list; mirror only for the fixture body of those cases | Load the board to discover endpoints |

## Default new HTTP structure (when Step C invents)

Use this **only** when there is no sample and no project convention to follow. Prefer the user's sample or project code when those exist.

### Common success envelope

```json
{
  "message": "<human-readable success message>",
  "data": {
    "<object related to the screen>": {
      // details of the object — fields from the UI specimen
    }
  }
}
```

Rules for new HTTP specs:
- Top level: `message` (human-readable success/error summary) + `data` (object **or** array for paginated lists).
- Inside `data`, name the key after the screen resource (e.g. `basket`, `sale`, `product`, `shop`) — not a generic `result` wrapper unless the project sample already uses one.
- Fill object details from the screen; show **null** for absent optional branches (comment type: `// object?` / nullable field notes).
- **Key naming:** JSON keys are either **camelCase** or **snake_case** — pick one style for the whole spec. Follow the sample or project code when present. When inventing (Step C), **ask the user** which to use; do not default to one without confirmation.
- Always label samples with **HTTP status + name** (see Rules).

### Amount / money values

When inventing (or when the sample does not already fix a money shape):

| Currency / amount precision | JSON type for the amount value | Example |
|---|---|---|
| **2 decimal places or fewer** (e.g. MYR, USD) | **integer** (minor units) | `"amount": 2250` for 22.50 MYR |
| **3 decimal places or more** | **string** (avoid float) | `"amount": "1.234"` |

- Pair amount with currency in one money object when both appear, e.g. `{ "amount": 2250, "currency": "MYR" }` or `{ "amount": "1.234", "currency": "…" }`.
- Comment the unit in samples when using integers: `// integer minor units (2 dp)`.
- If a project sample already uses string decimals for 2 dp currencies, **follow the sample** (sample wins).

### Date / dateTime values

When inventing (or when the sample does not already fix a date shape), all **dateTime** response (and request) values use ISO-8601 UTC with a `Z` suffix:

```json
"createdAt": "2026-12-09T14:30:00Z"
```

- Format: `YYYY-MM-DDTHH:mm:ssZ` (UTC). Do not use locale strings, epoch ms, or offsets like `+08:00` unless the project sample already does.
- Date-only fields (no time on the UI) may use `YYYY-MM-DD`; say so in a comment. Otherwise prefer full dateTime.
- If a project sample uses another shape, **follow the sample** (sample wins).

### PDF / file responses

**Default:** return the PDF as a **binary** HTTP response. Use **base64 inside JSON** only when the PDF must travel in the same JSON body as other fields (or the consumer can only read JSON). Prefer a **pre-signed URL** for large (roughly 10 MB+) or slow-to-generate files.

| Situation | Choice |
|---|---|
| Download / share / preview PDF | **Binary** (`Content-Type: application/pdf`) |
| PDF + other fields in one JSON body | **Base64** in a file object |
| Email / webhook / queue attachment | **Base64** in JSON |
| Large or async report | **Pre-signed URL** + `expiresAt` |

Binary response (default):

```http
HTTP/1.1 200 OK
Content-Type: application/pdf
Content-Disposition: attachment; filename="receipt-1042.pdf"
Content-Length: 84213

<raw PDF bytes>
```

- `attachment` = force download; `inline` = preview.
- Document `Accept: application/pdf` on the endpoint when supporting both PDF and JSON.

Base64 in JSON (only when required):

```json
{
  "message": "Invoice created successfully.",
  "data": {
    "invoice": { /* … */ },
    "pdf": {
      "filename": "invoice-123.pdf",
      "contentType": "application/pdf",
      "sizeBytes": 84213,
      "contentBase64": "JVBERi0xLjQK..."
    }
  }
}
```

- Always include `filename`, `contentType`, and `sizeBytes` with `contentBase64`.
- Standard base64, no `data:application/pdf;base64,` prefix, no line breaks.
- Prefer under ~5 MB for base64; note the ~33% size overhead.
- Local-first apps: `buildPdf` may return a **file path or raw bytes** for the platform share sheet — that is the on-device equivalent of binary, not a JSON base64 blob unless a wire API needs JSON.

### Related keys → one object

Keys that belong together as one concept must be nested under a single parent object — do not leave them as flat sibling fields.

```json
{
  "address": {
    "addressLine1": "...",
    "addressLine2": "...",
    "addressLine3": "...",
    "postalCode": "...",
    "city": "...",
    "state": "...",
    "country": "..."
  }
}
```

Same idea for money (`amount` + `currency`), name parts, geo, recipient blocks, etc. Name the parent after the concept (`address`, `totalAmount`, `originatorAccount`, …).

### List / history / transaction screens — pagination

Any screen that shows a long list (history, payments, transactions, search results) uses a **paginated** list response — not an unbounded naked array alone:

```json
{
  "message": "Zakat payments retrieved successfully.",
  "data": [ /* one object per visible row; count matches specimen UI */ ],
  "pagination": {
    "links": {
      "first": "https://api.example.com/v1/…?page=1",
      "last": "https://api.example.com/v1/…?page=1",
      "prev": null,
      "next": null
    },
    "meta": {
      "total": 11,
      "count": 11,
      "per_page": 25,
      "current_page": 1,
      "total_page": 1
    }
  }
}
```

- `data` is the **page of items** (array). Item count in the sample should match the phone specimen when possible (or a clear “page 1 of N” note).
- Include `pagination.links` (`first` / `last` / `prev` / `next`, null when absent) and `pagination.meta` (`total`, `count`, `per_page`, `current_page`, `total_page`).
- Document list query params: `page`, `per_page`, and any filters the UI has.

### Detail API — id from the list

Detail / show screens take the **id** (or stable key) from a list/history/transaction item:

- List item includes `"id": "…"`.
- Detail endpoint path uses that id, e.g. `GET /v1/zakat/payments/{id}` or `GET /v1/sales/{id}`.
- Detail success uses the same common envelope: `{ "message": "…", "data": { …full object… } }` (usually a single object in `data`, not a one-element array).
- On the board: connector from list row / “Open detail” → detail contract; note which list field becomes the path param.

### Errors (new HTTP)

```json
// HTTP 422 Unprocessable Entity — validation
{
  "message": "The given data was invalid.",
  "errors": {
    "amount": ["The amount field is required."]
  }
}
```

Also document auth/limit cases with status + name, e.g. `HTTP 401 Unauthorized`, `HTTP 404 Not Found`, `HTTP 429 Too Many Requests`, with a clear `message` (and `errors` / `error` body as the project sample dictates).

## Rules

- **Structure source wins:** catalog (`docs/api/conventions.json`) → sample → project code → design-derived default. Never silently mix envelopes.
- If the existing convention is weak, propose a better one with reasons and update `docs/api/conventions.json` only after the user agrees.
- **Local-first products:** Do not invent hosted HTTP for on-device work. Name repository / use-case operations (`SaleRepository.pay`) with `Success` / `Empty` / `Error(code)`. Spec real network only where the PRD needs it (e.g. Drive, shop Worker). Prefer mirror path `docs/features/<slug>/api/data-contract.md` when the primary surface is local; use `api-spec.md` when the primary surface is HTTP.
- Every screen state from the design (loading, empty, error variants) must map to a concrete response, local result, or failure — **and** appear on the board screen-flow.
- **UI copy is not an API concern.** User-visible strings belong in the design-system **Text Value** collection (`feature_role_purpose`, same shape as `strings.xml`). On the board, reference the Text Value key (or future `R.string.*`) next to each screen state; do not invent parallel copy tables that diverge from design. Format args stay `%1$s` / `%1$d`.
- **Local UI behaviour is not an API concern.** Button pressed colour, slider thumb/value while dragging, clear-icon emptying a field, bottom-nav tab animation, and text ellipsis/`maxLines` are client-only. Do not invent endpoints for them. On the board, mark those states `client` / `Text Value` / `playground pattern` and only spec the call that persists or fetches data.
- **Overflow & truncation:** long fields returned by the API (or stored locally) are still full strings. Truncation/ellipsis is a presentation rule from the design system. Document the raw field; do not shorten payloads to match the ellipsis specimen.
- **Nullable fields in JSON samples:** Always comment nullable fields with the type — when `null` **and** when a value is present (e.g. `"qurban": null // object?`, `"nisab_amount": { "amount": "30000.00", "currency": "MYR" } // Money?`). Do not encode types as payload strings.
- **HTTP samples:** Label every network sample with **HTTP status + reason + error name** (especially errors). Success: `// HTTP 200 OK — Success`. Unreachable/timeout with no body still names the client/local mapped code when relevant.
- **Samples match the screen beside them:** Request/response JSON must mirror what the specimen UI shows. If the phone lists 3 products, Success `data` has **3** matching objects. Same for ticket lines, history rows, receipt lines, shop name. Do not shrink a three-row UI into a one-item sample.
- **PDF / files:** Default to binary `application/pdf` responses. Base64 in JSON only when the file must ride inside JSON; pre-signed URL for large/async. Document the choice on the board next to Share/Download screens.
- Nothing is done until the user reviews the **board**, the mirror, and `catalog.json`.
- **Board ↔ mirror ↔ catalog lock (mandatory):** Whenever the contract changes (endpoints, request/response shapes, status codes, headers, errors, screen-flow triggers, conventions), update the **board, the markdown mirror, and `catalog.json` in the same turn**. Update `docs/api/conventions.json` in that same turn only when the project rules themselves changed. Do not leave one side ahead of the others. Apply the same rule for user corrections mid-review (“update the 403 note”, “fix the Save flow”, etc.), then re-save the board under `docs/features/<slug>/api/`. If FigCraft write confinement blocks that path, edit via an allowed temp path and **copy** the `.figcraft` back into `docs/features/<slug>/api/` before finishing.
- **Code does not write the catalog.** Never refresh `catalog.json` or `conventions.json` from a client, model, or use case edit. Drift is a report: fix the code, or change the spec in this skill.

## Workflow

```
- [ ] 0. Structure discovery (catalog → sample → code → design link)
- [ ] 1. Load feature.md, PRD, screen design
- [ ] 2. Lock conventions from the structure source (or default new HTTP)
- [ ] 3. Draft operation or endpoint list per screen (lists paginated; details by id)
- [ ] 4. Confirm with user (structure source + conventions + list + board tool)
- [ ] 5. Build board (ATLASX layout)
- [ ] 6. Write markdown mirror + catalog.json (+ conventions.json if new or changed)
- [ ] 7. Update feature.md
- [ ] 8. Review gate
```

### 0. Structure discovery
Run **Step 0 → A → B → C** above. Do not draft full JSON bodies until the structure source is known (or local-first is confirmed). When Step 0 hits, do not open API clients.

### 1. Load context
Read `feature.md`, `PRD.md`, and the screen pages (`get_metadata` / FigCraft / Figma). List screens × states × data each screen shows or sends. Capture the happy-path and error **screen flow** from the storyboard (ordered frames and navigate/overlay links).

### 2. Lock conventions
From the structure source, fill:

| Convention | Source value | Keep / change? |
|---|---|---|
| Envelope | e.g. `{ message, data }` or `Success\|Empty\|Error` | |
| Errors | e.g. `{ message, errors }` + HTTP status names | |
| Pagination | e.g. `pagination.links` + `pagination.meta` | |
| Naming | `camelCase` **or** `snake_case` (one only; ask if inventing) | |
| Dates / money | dateTime: `YYYY-MM-DDTHH:mm:ssZ`; amount: integer if ≤2 dp, string if ≥3 dp | |
| Related groups | e.g. flat address* → one `address` object | |
| Detail path key | e.g. `data[].id` → `GET …/{id}` | |

If inventing (Step C), use **Default new HTTP structure** and say so explicitly in the confirm message.

### 3. Draft operations or endpoints
For each screen: method+path **or** `Repository.op`, purpose, auth, request (headers, params, body / args), responses or results (success, empty, each error), idempotency/retry, caching.

- **List / history / transaction** → paginated `data` array + `pagination`.
- **Detail** → path id from the list item; full object in `data`.
- Reuse an existing catalog operation when `path` or `op` already exists; set `reuses` to `docs/features/<other>/api/catalog.json#<id>` and do not invent a second shape.

### 4. Confirm
Present in one message:
1. **Structure source** (catalog / sample / project code / derived default / local-first).
2. Convention summary (envelope, dateTime `…Z`, amount types ≤2 dp integer / ≥3 dp string, related-key nesting, pagination, **key naming: camelCase or snake_case**).
3. The operation/endpoint list per screen (mark which are paginated; which detail paths use list ids).
4. **Board tool choice:** FigCraft board or FigJam — wait for an explicit pick (or confirmation of the Recommended default).

Do not build the board until structure source, conventions (including key naming when inventing), **and** board tool are approved.

### 5. Build the board (ATLASX Technical layout)
Board title: `🔌 API Spec — <Feature>` (or `🔌 Data contract — <Feature>` when local-first).

**Layout pattern (required):** Match ATLASX Technical screen clusters — **not** an overview of stickies alone.

Per storyboard screen (vertical chain, top → bottom):
1. **Phone / screen on the left** — exported PNG of the design storyboard frame (or a FigJam screen embed). ~phone-width (~393). Boards cannot host live design instances; use `file.placeImage` / export.
2. **Full contract code block(s) on the right** — headed `Op: Repository.method(...)` or `API: METHOD url…` / `Worker: METHOD /v1/…` with **full** Request + Success / Empty / Error JSON (and notes). One block for enter/load; a second for continue/submit when the screen has both. Live/network surfaces get a Worker/HTTP block beside the local op when both apply. Paginated list screens show the full `{ message, data, pagination }` sample. Detail screens show `GET …/{id}` with id called out from the list.
3. **Labeled trigger connectors** from phone → code block(s): `Enter this screen`, `Click Continue`, `Open detail`, `Click Pay`, `Confirm Void`, `After success…`, etc. (`board.connector` with `label`, or FigJam equivalent).

Required sections, in order:
1. **Header strip** — feature, version, links to design + markdown mirror, structure source + conventions one-liner.
2. **Per-screen rows** — phone left + full enter/submit (and Worker when live) code blocks right + labeled connectors. Cover every design state. Same contract for iOS if Android Medium is the source of truth.
3. **Footer strip** — ops with no storyboard yet as code blocks only.
4. **Error code table** — once at the bottom: HTTP status / name → meaning → UI / Text Value key (or local `Error(code)` map).
5. **Open questions** — stickies.

Do **not** ship an overview-only board of stickies/shapes without screen frames and full JSON bodies. A high-level flow map may accompany the ATLASX rows; it does not replace them.

### 6. Markdown mirror + catalog
Write `docs/features/<slug>/api/api-spec.md` **or** `docs/features/<slug>/api/data-contract.md` (local-first) with the same operations/endpoints, screen-flow summary, and JSON/result examples. The board is what the user reviews for flow coverage. The mirror keeps the full samples.

In the same turn write `docs/features/<slug>/api/catalog.json` using the schema under **API catalog**. Create or update `docs/api/conventions.json` when this session approved a new or changed structure source. Leave conventions untouched when Step 0 reused them.

**Sync rule:** After every contract edit (including later iterations), update the board, the mirror, and `catalog.json` in the **same turn**. Never report a spec change as done with only one side updated.

### 7. Update feature.md
In `docs/features/<slug>/feature.md` (feature root — not under `api/`), set `API board tool`, "API spec (board)" to `docs/features/<slug>/api/<slug>-api.figcraft` (or the FigJam URL), "API spec mirror" to `docs/features/<slug>/api/api-spec.md` (or `data-contract.md`), "API catalog" to `docs/features/<slug>/api/catalog.json` and `docs/api/conventions.json`. Log structure source, convention decisions, board-tool choice, and storage under `api/`.

### 8. Review gate
Share the FigCraft path (`docs/features/<slug>/api/<slug>-api.figcraft`) or FigJam URL, a screenshot of at least one full ATLASX row (phone + code blocks + labeled connector), the mirror, `catalog.json`, and a coverage table (screen state → response/failure). Wait for approval; iterate. Any follow-up edit requested during review must refresh **board, mirror, and catalog** before asking again.
