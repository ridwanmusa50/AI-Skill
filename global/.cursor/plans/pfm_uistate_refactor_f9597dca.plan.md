---
name: PFM UiState refactor
overview: Migrate PFM dashboard tile/ViewModel from a custom sealed `PfmDashboardState` to shared `:core:util` `UiState<PfmMonthlyHighlight>`, tighten Kotlin with scope functions, and update unit tests — matching existing retail card ViewModels.
todos:
  - id: vm-uistate
    content: Refactor PfmDashboardViewModel to StateFlow<UiState<PfmMonthlyHighlight>>; remove PfmDashboardState
    status: completed
  - id: tile-scope
    content: Update PfmDashboardTile for UiState + binding.apply / onClick / safe inflate
    status: completed
  - id: tests
    content: Update PfmDashboardViewModelTest assertions; run unit tests
    status: in_progress
isProject: false
---

# PFM dashboard: UiState + scope-function refactor

## Recommendation (locked)

Use shared [`UiState`](core/util/src/main/java/com/backbase/retail/core/util/UiState.kt) from `:core:util` as `StateFlow<UiState<PfmMonthlyHighlight>>`.

This matches existing retail patterns (e.g. credit-card ViewModels) and removes a one-off sealed hierarchy that mostly duplicated Loading / Empty / Success / NoInternet / Error.

```mermaid
flowchart LR
  Tile[PfmDashboardTile] -->|collect| StateFlow
  StateFlow["StateFlow UiState PfmMonthlyHighlight"]
  VM[PfmDashboardViewModel] --> UseCases
  UseCases --> StateFlow
```

### State mapping

| Current `PfmDashboardState` | New `UiState` |
|---|---|
| `Loading`, `DismissingBanner` | `UiState.Loading` (tile already treats dismiss as loading) |
| `Empty` | `UiState.Empty` |
| `Highlight(message, month)` | `UiState.Success(PfmMonthlyHighlight)` — reuse domain model |
| `Error.NoInternet` | `UiState.NoInternet` |
| `Error.Generic` | `UiState.Error()` |
| `Error.UserProfileUnavailable` | `UiState.Error(error = PROFILE_UNAVAILABLE)` with a private const in the ViewModel file so the tile can still show profile-specific copy |

Do **not** invent a second local sealed state. Do **not** extend `:core:util` `UiState` for one PFM case.

## Files to change

1. [`PfmDashboardViewModel.kt`](retail/src/main/java/com/backbase/modelbank/retailbankingapp/journey/dashboard/pfm/PfmDashboardViewModel.kt)
2. [`PfmDashboardTile.kt`](retail/src/main/java/com/backbase/modelbank/retailbankingapp/journey/dashboard/pfm/PfmDashboardTile.kt)
3. [`PfmDashboardViewModelTest.kt`](retail/src/test/java/com/backbase/modelbank/retailbankingapp/journey/dashboard/pfm/PfmDashboardViewModelTest.kt)

## ViewModel changes

- Replace `PfmDashboardState` with `UiState<PfmMonthlyHighlight>`; delete the sealed class at the bottom of the file.
- Keep load/dismiss job cancellation and cache fields as-is.
- `load` skip condition: allow reload when current state is `Loading`, `Error`, `NoInternet`, or `ServerError` (equivalent to old “Loading or Error”).
- Map UseCase results with exhaustive `when` → `UiState.*`.
- `dismissHighlight`: capture prior `UiState.Success` with `as?`, emit `Loading`, on API failure restore that Success (same UX as today).
- Use scope functions where they clarify intent, e.g. `arrangementId?.takeIf { it.isNotBlank() }?.also { cachedArrangementId = it }`, and `highlight?.let { UiState.Success(it) } ?: UiState.Empty`.

## Tile changes

- Observe `viewModel.state` and `when` on `UiState` branches (`Loading`, `Success`, `Empty`, `NoInternet`, `Error` with profile vs generic).
- Collapse repeated `binding?.` into `binding?.apply { ... }` / `with(binding ?: return)` in `show*` helpers.
- Wire CTA clicks with `onClick { }` (project convention) instead of `setOnClickListener`.
- Inflate without `!!`: `DashboardJourneyPfmTileBinding.inflate(...).also { binding = it }.root`.
- Keep behavior identical: shimmer, highlight card, empty content, no-internet template, retry on generic error, profile-missing copy when `error == PROFILE_UNAVAILABLE`.

## Tests

Update assertions in [`PfmDashboardViewModelTest.kt`](retail/src/test/java/com/backbase/modelbank/retailbankingapp/journey/dashboard/pfm/PfmDashboardViewModelTest.kt):

- Highlight → `UiState.Success` + message
- Dismiss in-flight → `UiState.Loading` (was `DismissingBanner`)
- Dismiss success → `UiState.Empty`
- Dismiss fail → restored `Success`
- No internet / generic / null highlight → `NoInternet` / `Error()` / `Empty`

## Out of scope

- XML / drawable / string changes
- UseCase or Koin wiring
- Other dashboard tiles
- Extending shared `UiState` in `:core:util`

## Verify

```bash
./gradlew :retail:testDevelopDebugUnitTest --tests "*.PfmDashboardViewModelTest" --no-daemon
```
