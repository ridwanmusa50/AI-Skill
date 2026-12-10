---
name: create-unit-test
description: Creates unit (and widget/UI where the project uses them) tests for a feature from its PRD requirements, screen states (Figma or FigCraft), and API spec, including edge cases, error paths, screen size classes, and dummy JSON response fixtures generated from the API spec. Maps every test to a PRD requirement ID. Use when the user asks to write, generate, or add unit tests for a feature.
disable-model-invocation: true
---

# create-unit-test

Generate tests that prove the PRD, the screen states, and the API contract — not just the happy path.

**Related skill:** follow `test-driven-development` principles where code doesn't exist yet.

## Rules

- Present the test matrix first and get approval before writing test files.
- Follow the project's existing test framework, folder layout, naming, mocking library, and fixture loader. Don't add a new test dependency without asking.
- Read `docs/features/<slug>/api/catalog.json` for the case list (success, empty, each error). Copy fixture bodies from the mirror examples for those cases only — field names, types, and nullability must match the catalog. Do not update the catalog from tests or from code.
- Tests are deterministic: no real network, no real time (inject clock), no random without a seed.
- Never `git commit` or `git push`.

## Workflow

```
- [ ] 1. Load inputs
- [ ] 2. Detect test conventions
- [ ] 3. Build test matrix
- [ ] 4. Confirm matrix
- [ ] 5. Create JSON fixtures
- [ ] 6. Write tests
- [ ] 7. Run + report coverage
- [ ] 8. Review gate
```

### 1. Load inputs
`feature.md`, `PRD.md` (FR/EC/NFR IDs and acceptance criteria), the design spec state matrix, error table, and layout per size class (read with the `Design tool` in `feature.md`), `docs/design-system.md` (size classes), `docs/api/conventions.json`, `docs/features/<slug>/api/catalog.json`, the mirror only for fixture bodies (`api-spec.md` or `data-contract.md`), and the implemented code.

### 2. Detect conventions
Find existing tests and fixtures; record framework (e.g. `flutter_test` + `mocktail`, JUnit + MockK, XCTest, Jest/Vitest), fixture folder, and helpers.

| Stack | Typical fixture path |
|---|---|
| Flutter/Dart | `test/fixtures/<feature>/` |
| Android | `src/test/resources/<feature>/` |
| iOS | `<Target>Tests/Fixtures/<feature>/` |
| JS/TS | `__fixtures__/<feature>/` or `test/fixtures/<feature>/` |

Use the existing path if one exists.

### 3. Build test matrix

| Test ID | Layer | Scenario | Given / When / Then | Fixture | PRD ID |
|---|---|---|---|---|---|
| T-1 | Model | Parse success response | ... | `get_x_success.json` | FR-1 |
| T-2 | Repository | 500 maps to ServerError | ... | `get_x_error_500.json` | EC-3 |
| T-3 | ViewModel/Bloc | Loading → Empty | ... | `get_x_empty.json` | EC-1 |

Cover per layer:
- **Models:** success, empty lists, null/missing optional fields, unknown enum values, wrong types, large numbers, money precision, date/timezone parsing.
- **Repository/service:** each HTTP error in the spec, timeout, offline, malformed JSON, token expiry/refresh, retry limits, cancellation.
- **State (ViewModel/Bloc/Cubit/Store):** every state transition in the state matrix, double-tap/duplicate requests, retry after error, dispose mid-request.
- **Validation/business rules:** boundaries (min, max, min-1, max+1), empty strings, whitespace, special characters, locale formats.
- **Widget/UI (if the project has them):** each screen state renders the spec'd component and copy; render at each size class from `docs/design-system.md` (e.g. Flutter `tester.view.physicalSize` + `devicePixelRatio`, Compose `DeviceConfigurationOverride`, SwiftUI previews/snapshot sizes) and at 1.3× font scale — no overflow, correct layout switch (e.g. two-pane on fold open), state kept after a size change (fold/unfold).

### 4. Confirm
Show the matrix and the fixture list. Wait for approval.

### 5. Fixtures
Name: `<endpoint>_<case>.json` (e.g. `get_wallet_success.json`, `get_wallet_error_401.json`). One file per `success`, `empty`, and `errors` entry on the catalog operation, plus malformed/edge files needed by the matrix. Take the JSON body from the mirror sample for that operation.

### 6. Write tests
Arrange-Act-Assert; test names describe behaviour and include the test ID (e.g. `'T-2 maps 500 to ServerError'`). Mock only boundaries (HTTP client, storage, clock).

### 7. Run + report
Run the suite (with coverage if available). Fix failing tests that are test bugs; report product bugs instead of hiding them.

### 8. Review gate
Share files created, pass/fail results, coverage %, and a PRD traceability table (PRD ID → tests). Update `feature.md` with the fixtures link. Wait for approval.
