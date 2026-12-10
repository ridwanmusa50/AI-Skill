---
name: PFM debounced search
overview: Align PFM transaction search with the industry-standard Kotlin Flow debounce pipeline, fix the StateFlow distinctUntilChanged compile error, and codify the pattern in a Cursor rule for future AI sessions.
todos:
  - id: refactor-vm
    content: Refactor PfmTransactionsSearchViewModel to StateFlow + debounce selector + distinctUntilChanged + collectLatest
    status: completed
  - id: tests
    content: Keep existing debounce tests green; add stale-response cancellation test if missing
    status: completed
  - id: cursor-rule
    content: Add .cursor/rules/24-debounced-search.mdc (+ optional AGENTS.md pointer)
    status: completed
  - id: verify
    content: Compile developDebug Kotlin and run PfmTransactionsSearchViewModelTest
    status: completed
isProject: false
---

# PFM Debounced Search + Atlas Standard

## Verdict on the Medium article

Yes — that article’s pipeline is the right senior pattern. It matches other solid sources (CodeToDeploy Flow operators, Stackademic interview bank, kotlinx.coroutines docs):

```text
queryFlow → debounce → distinctUntilChanged → flatMapLatest/mapLatest/collectLatest → API
```

- `debounce` — stop API spam while typing
- `distinctUntilChanged` — skip re-search when the debounced value equals the last searched value
- `flatMapLatest` / `collectLatest` / `mapLatest` — cancel in-flight search so stale responses cannot overwrite newer results

**What broke the build:** calling `distinctUntilChanged()` *directly* on a `StateFlow` is `DeprecationLevel.ERROR` (Operator Fusion — StateFlow already conflates equals). That is not “don’t use distinctUntilChanged”; it is “don’t apply it as the first operator on StateFlow.” After `debounce(...)` the type is a cold `Flow`, so `.distinctUntilChanged()` is valid and recommended.

## Current code vs target

[`PfmTransactionsSearchViewModel.kt`](retail/src/main/java/com/backbase/modelbank/retailbankingapp/journey/pfm/transactions/PfmTransactionsSearchViewModel.kt) already has a SharedFlow + debounce + flatMapLatest sketch, but it is still junior-ish:

- Dual sources of truth: `_state.searchQuery` + separate `searchQueries` SharedFlow
- Blank clear handled twice (immediate in `onSearchQueryChanged` + again in the pipeline)
- Awkward `flatMapLatest { flow { …; emit(Unit) } }.collect {}` instead of `collectLatest`
- Manual stale-query guards that duplicate what cancellation should own

```mermaid
flowchart LR
  UI[Fragment text changes] --> onChanged[onSearchQueryChanged]
  onChanged --> querySF[MutableStateFlow query]
  querySF --> deb["debounce blank=0ms else 300ms"]
  deb --> duc[distinctUntilChanged]
  duc --> latest[collectLatest]
  latest --> api[PfmTransactionsUseCase]
  latest --> uiState[UI StateFlow]
```

## Canonical Atlas pattern (what we will implement)

```kotlin
private val searchQuery = MutableStateFlow("")

init {
    viewModelScope.launch {
        searchQuery
            .debounce { q -> if (q.isBlank()) 0L else SEARCH_DEBOUNCE_MS }
            .distinctUntilChanged() // OK: after debounce this is Flow, not StateFlow
            .collectLatest { query ->
                loadMoreJob?.cancel()
                if (query.isBlank()) {
                    resetResults()
                    return@collectLatest
                }
                searchTransactions.clear()
                currentPage = 0
                lastPage = 1
                loadSearchPage(page = 1, isInitial = true, queryForRequest = query)
            }
    }
}

fun onSearchQueryChanged(query: String) {
    val trimmed = query.trim()
    searchQuery.value = trimmed
    _state.update { it.copy(searchQuery = trimmed) }
}
```

Defaults locked in:

- Debounce: **300ms** (keep `SEARCH_DEBOUNCE_MS`)
- Blank query: **0ms debounce** via selector overload (keeps existing immediate-clear test)
- No min-length filter (current product behavior)
- Keep pagination (`loadNextPage`) outside the debounce pipeline
- Do **not** migrate legacy `Handler`/`DebouncedTextWatcher` in digital-onboarding

## Implementation tasks

### 1. Refactor PFM search ViewModel

**File:** [`retail/.../PfmTransactionsSearchViewModel.kt`](retail/src/main/java/com/backbase/modelbank/retailbankingapp/journey/pfm/transactions/PfmTransactionsSearchViewModel.kt)

- Replace `MutableSharedFlow` query channel with `MutableStateFlow("")`
- Use `debounce { }` timeout selector for blank vs non-blank
- Replace `flatMapLatest + flow + collect {}` with `collectLatest`
- Remove duplicate immediate `resetResults()` from `onSearchQueryChanged` (pipeline handles blank at 0ms)
- Prefer structured cancellation from `collectLatest`; keep only necessary defensive guards
- Ensure compile succeeds (no bare `StateFlow.distinctUntilChanged()`)

### 2. Keep / tighten unit tests

**File:** [`retail/.../PfmTransactionsSearchViewModelTest.kt`](retail/src/test/java/com/backbase/modelbank/retailbankingapp/journey/pfm/transactions/PfmTransactionsSearchViewModelTest.kt)

Keep existing debounce tests green. Add one race-cancellation test if missing: slow first search must not overwrite results of a newer query.

### 3. Codify for future AI sessions

**Create:** [`.cursor/rules/24-debounced-search.mdc`](.cursor/rules/24-debounced-search.mdc)

- `alwaysApply: false`
- globs for `*Search*ViewModel*` / ViewModels; description mentions search-as-you-type
- Document required operator order, StateFlow pitfall, blank=0ms debounce selector, forbid Handler/TextWatcher debounce for new search
- Short do/don’t snippet matching the PFM implementation
- Optional one-line pointer in [`AGENTS.md`](AGENTS.md)

### 4. Verify

- `./gradlew :retail:compileDevelopDebugKotlin`
- `./gradlew :retail:testDevelopDebugUnitTest --tests "*PfmTransactionsSearchViewModelTest*"`

## Out of scope

- Migrating `DebouncedTextWatcher` in digital-onboarding
- Extracting a shared `:core:util` helper on this pass
- Changing Fragment UI / min query length / debounce duration
