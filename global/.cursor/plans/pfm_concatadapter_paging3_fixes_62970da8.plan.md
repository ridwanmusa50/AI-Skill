---
name: PFM ConcatAdapter Paging3 Fixes
overview: Follow-up to the PFM ConcatAdapter change. Fix the review flaws (ripple, hardcoded dp, defeated equality checks, header lambda capture) and migrate the transactions list and search screens from hand-rolled paging to Paging 3 using the existing :core:util paging pieces. Written so another AI can implement it phase by phase.
todos:
  - id: phase-a
    content: "Phase A: ripple drawable for rows, XML spacing tokens in search header, remove dead onViewRecycled, disable header change animations, clear adapters in onDestroyView"
    status: completed
  - id: phase-b
    content: "Phase B: replace onBoundExtras lambdas with explicit header UI data classes and injected callbacks; real equality checks in both header adapters"
    status: completed
  - id: phase-c
    content: "Phase C: extend PagingLoadStateAdapter in :core:util with optional itemBackgroundRes (+ test update)"
    status: completed
  - id: phase-d
    content: "Phase D: migrate list ViewModel, adapter (PagingDataAdapter), chrome mapper and fragment to Paging 3"
    status: completed
  - id: phase-e
    content: "Phase E: migrate search ViewModel (debounce, flatMapLatest, Pager) and fragment to Paging 3, sharing the mapper and separator code"
    status: completed
  - id: phase-f
    content: "Phase F: write/rewrite tests (search VM, list VM, mapper, chrome mappers, adapter equality, PagingLoadStateAdapter)"
    status: completed
  - id: verify
    content: Run compile and unit tests with package filters, read output, do manual device checklist or state it was not done
    status: completed
  - id: wrap-up
    content: Update concat-adapter-atlas.md, /remember save, /imprint, 4-axis review
    status: completed
isProject: false
---

# PFM ConcatAdapter follow-up: fixes + Paging 3 migration

## 0. Read this first

- **Decisions already made by the user:**
  - Migrate list and search to **Paging 3**, reusing `PageIndexedPagingSource`, `pageIndexedPagingConfig` and `PagingLoadStateAdapter` from `:core:util`.
  - **Light** header refactor: keep one header adapter per screen. Fix its equality, rebind and lambda-capture problems. Do NOT split it into several adapters.
- **Scope lock:** only the PFM transactions list and search screens (plus one small optional extension in `:core:util`). Do not touch spending insight, transaction detail, the filter bottom sheet, the filter chips row, or `PfmTransactionFilterViewModel`.
- **Rules that apply** (from `AGENTS.md` and `.cursor/rules/*.mdc`):
  - XML + ViewBinding only, no Compose.
  - Design tokens only (`?spacerMedium`, `?radiusMedium`, `@color/`). No hardcoded dp/sp/hex.
  - `onClick` (throttled) instead of `setOnClickListener`.
  - `isVisible` instead of `View.VISIBLE/GONE` toggles.
  - Reuse `:core:util` / `:core:ui` first. If a shared helper is almost right, extend it with tests instead of forking.
  - Search-as-you-type must follow `.cursor/rules/24-debounced-search.mdc`: `debounce`, then `distinctUntilChanged`, then `flatMapLatest`.
  - A new feature or fix needs unit tests (MockK, `runTest`, backtick test names).
  - A 401 (`Unauthorized`) must always call `endSessionAndCloseToRetailRoot()`.
  - No new dependencies. `backbase.paging.testing` is already a `testImplementation` of `:retail` (`retail/build.gradle.kts:313`).
- **Do not commit, push or open a PR** unless the user asks.
- **Windows/PowerShell:** no `&&` (use `;`). Do not pipe Gradle through `Select-Object`, because it buffers and hangs. If `classes.jar` or `R.jar` is locked, run `./gradlew --stop` and rebuild (`windows-gradle-file-lock` skill).

## 1. Current state (what exists after the first ConcatAdapter pass)

All paths are under `retail/src/main/`. Kotlin is under `java/com/backbase/modelbank/retailbankingapp/journey/pfm/transactions/`.

- **Fragments:**
  - `PfmTransactionsListFragment.kt` and `PfmTransactionsSearchFragment.kt`.
  - Each builds `ConcatAdapter(Config(isolateViewTypes=true), headerAdapter, listAdapter, footerAdapter)` on a single `RecyclerView` (`contentRecyclerView`). There is no `NestedScrollView` any more.
- **List adapter:** `PfmTransactionsListAdapter.kt` is a `ListAdapter<PfmTransactionsListItem, ...>` with `SectionHeader` and `Transaction` view types.
- **Chrome adapters:**
  - List screen: `PfmTransactionsListHeaderAdapter.kt`, `PfmTransactionsListFooterAdapter.kt`.
  - Search screen: `PfmTransactionsSearchChromeAdapters.kt` (header and footer).
  - Layouts: `res/layout/item_pfm_transactions_{list,search}_{header,footer}.xml`.
- **Card look:** `PfmTransactionsCardInsetDecoration.kt` applies only left/right insets to list rows. Backgrounds come from `res/drawable/bg_pfm_transactions_card{,_top,_middle,_bottom}.xml`.
- **Paging is manual:**
  - `PfmTransactionsListViewModel.kt` has `currentPage`, `lastPage`, `isLoadingPage`, `loadedTransactions`, `loadNextPage()`, and state fields `isLoading`, `isLoadingMore` and `items`.
  - `PfmTransactionsSearchViewModel.kt` has the same pattern.
  - Both fragments have a copy-pasted `OnScrollListener` that calls `viewModel.loadNextPage()` on every downward scroll.
  - The list-building helper `buildPfmTransactionsListItems` is in `PfmTransactionsListItems.kt`.
- **Existing tests:** only `retail/src/test/.../pfm/transactions/PfmTransactionsSearchViewModelTest.kt` (debounce, stale result, NoResults, NoInternet). There is no list ViewModel test and there are no adapter tests.
- **Reference implementation to mirror** (credit card transactions, already on Paging 3):
  - `retail/.../journey/cards/cardsmanagement/creditCard/transaction/TransactionListViewModel.kt` (`Pager` + `PageIndexedPagingSource`, `flatMapLatest`, `cachedIn`, `insertSeparators` for date headers).
  - `.../TransactionListActivity.kt` (`loadStateFlow`, `PagingErrorThrowable`, an Unauthorized append error, `refresh()`, `retry()`).
  - `.../adapter/TransactionListAdapter.kt` (`PagingDataAdapter`).
  - Test: `retail/src/test/.../creditCard/transaction/TransactionListPagingTest.kt` (uses `asSnapshot` and `MainCoroutineScopeRule`).
- **Shared paging in `:core:util`** (`core/util/src/main/java/com/backbase/retail/core/util/paging/`):
  - `PageIndexedPagingSource(pageSize, firstPage, loadPage: suspend (Int) -> UiState<List<T>>)`. It ends pagination when `data.size < pageSize`, and it must receive `UiState.Success(emptyList())` for an empty page.
  - `pageIndexedPagingConfig(pageSize)`.
  - `PagingErrorThrowable(uiState)`.
  - `PagingLoadStateAdapter(showEndOfList, onRetry)`.

## 2. Flaws to fix (with locations)

1. **Equality check is defeated.**
   - `PfmTransactionsListHeaderAdapter.submit` always calls `notifyItemChanged(0, PAYLOAD_EXTRAS)` when the snapshot is equal, because the Fragment always passes a new `onBoundExtras` lambda.
   - So `bindAccountSummary` and `setupQuickActions` (which rebuild `ButtonGroup`) run on every state emission.
   - `PfmTransactionsSearchHeaderAdapter.submit` has the same problem (`if (!chromeChanged && onBoundExtras == null) return`).
2. **Row ripple lost.**
   - `PfmTransactionsListAdapter.onCreateViewHolder` calls `setBackgroundResource(bg_pfm_transactions_card_middle)` on the row root.
   - This overwrites `?attr/selectableItemBackground` declared in `item_transactions.xml` (about line 9).
3. **Hardcoded dp.**
   - `PfmTransactionsSearchHeaderAdapter.ViewHolder.bind` uses `(16 * density).toInt()`, `(8 * density).toInt()` and `minimumHeight`.
   - This violates the design-token rule.
4. **Manual paging duplicates `:core:util` paging.**
   - Copy-pasted scroll listeners and ViewModel paging state (see section 1).
5. **Header adapters capture state in a lambda** (`onBoundExtras`) and keep a no-op `onViewRecycled` override (search header).
6. **No tests** for the new adapters, the state-to-chrome mapping, or paging behaviour.
7. **Smaller items:**
   - Clear adapters in `onDestroyView` (`contentRecyclerView.adapter = null`).
   - Disable change animations on the header.
   - Verify the card corners and the seam between header, rows and footer look like the previous design.

## 3. Target architecture (Paging 3)

```mermaid
flowchart LR
  VM["ViewModel"] -->|"Flow of PagingData"| Frag["Fragment"]
  Frag -->|"submitData"| PDA["PfmTransactionsListAdapter (PagingDataAdapter)"]
  PDA -->|"loadStateFlow"| Chrome["chrome mapper (pure function)"]
  VMState["account/filter StateFlow"] --> Chrome
  Chrome -->|"Header UI, Footer UI"| Concat["ConcatAdapter: header, list, loadStateFooter, cardFooter"]
```

Adapter order in the `ConcatAdapter` (both screens): `headerAdapter`, `listAdapter` (PagingDataAdapter), `loadStateAdapter` (`PagingLoadStateAdapter`), `cardFooterAdapter`.

### 3.1 Phase A: independent small fixes (do first, compile after)

These do not depend on Paging and can be shipped alone.

- **Ripple (flaw 2).**
  - Add `res/drawable/bg_pfm_transactions_card_row.xml`: a `<ripple>` (color `?attr/colorControlHighlight`) that wraps the existing `bg_pfm_transactions_card_middle` shape as its content.
  - Use `bg_pfm_transactions_card_row` for **transaction rows only**. Keep `bg_pfm_transactions_card_middle` for section headers.
  - Prefer setting the row background in XML. If that means editing `item_transactions.xml`, first check who else includes it (`Grep item_transactions`) so other screens do not change. Otherwise keep `setBackgroundResource` in the adapter but with the new ripple drawable.
- **Spacing tokens (flaw 3).**
  - In `item_pfm_transactions_search_header.xml`, set the vertical padding of the shimmer and state children with `?spacerMedium`.
  - Add a `View` (or `Space`) `topSpacer` with height `?spacerSmall`. It is visible only when neither the shimmer nor the state view is shown (the "thin card top" case).
  - Verify the attr names exist in `core/ui/src/main/res/values/generated_attrs.xml`.
  - Remove `density`, `setPadding` and `minimumHeight` from `PfmTransactionsSearchHeaderAdapter.ViewHolder.bind`.
- **Dead code.** Remove the no-op `onViewRecycled` override.
- **Animations.** On both `contentRecyclerView`s: `(itemAnimator as? SimpleItemAnimator)?.supportsChangeAnimations = false`.
- **Lifecycle.** In `onDestroyView` of both fragments: `binding.contentRecyclerView.adapter = null`.

### 3.2 Phase B: header adapters without lambda capture (flaws 1 and 5)

Light refactor: still one header adapter per screen.

- **List header.**
  - Replace the private `HeaderSnapshot` and the `onBoundExtras` lambda with an explicit `internal data class PfmTransactionsListHeaderUi` in `PfmTransactionsListHeaderAdapter.kt`. Fields:
    - `monthLabel: String`
    - `account: AccountUi?` — a small data class with `id`, `name`, `number`, `balance`, `currencyCode`. Use plain values, not `ProductSummaryItem`, so equality is reliable.
    - `showAccountShimmer: Boolean`
    - `showListShimmer: Boolean`
    - `error: HeaderError?` — enum or sealed: `NoInternet`, `Generic`, `Empty`.
    - `hasListContinuation: Boolean`
  - Constructor injects stable callbacks: `onMonthFilterClick`, `onRetry`, and a `bindAccount: (ItemPfmTransactionsListHeaderBinding, AccountUi) -> Unit` provided by the Fragment. The Fragment keeps `setupQuickActions` and the `productMapper` logic because they need Context, nav and the config helper.
  - `submit(ui)`: `if (ui == current) return`, else store it and `notifyItemChanged(0)`. `bindAccount` only runs inside `onBindViewHolder`, so it runs only when the UI model actually changed.
  - Error rendering (`NoInternet`, `Generic`, `Empty`) moves into the ViewHolder or a private function. Unauthorized is NOT a header state: the Fragment handles it directly.
- **Search header.**
  - Same shape: `PfmTransactionsSearchHeaderUi(visible, showShimmer, error: NoInternet|Generic|null, hasListContinuation)`.
  - Constructor takes `onRetry`.
  - `submit(ui)` returns early on equality, otherwise insert/remove/change by `visible`.
  - Remove `onBoundExtras`.
- **Footers.** The static card footer (`PfmTransactionsListFooterAdapter`, `PfmTransactionsSearchFooterAdapter`) keeps only the card-bottom background and the list note. The load-more shimmer moves to `PagingLoadStateAdapter` (see 3.3).

### 3.3 Phase C: shared load-state footer in `:core:util` (extend, do not fork)

- `PagingLoadStateAdapter` currently has a transparent root. Inside the PFM card it must look like a card row.
- Extend it with an optional constructor parameter `@DrawableRes itemBackgroundRes: Int? = null`. In `onCreateViewHolder`, if it is set, call `binding.root.setBackgroundResource(...)`. The default keeps every existing caller unchanged.
- Update `core/util/src/test/.../paging/PagingLoadStateAdapterTest.kt` to cover the new parameter.
- Pass `R.drawable.bg_pfm_transactions_card_middle` from both PFM fragments. Extend the inset decoration's `isListItem` to also return true for `loadStateAdapter`.
- This replaces the custom shimmer footer. The load-more indicator becomes the shared spinner (same as the credit-card list). This is a small visible change, so mention it in the final summary.

### 3.4 Phase D: List screen to Paging 3

**ViewModel (`PfmTransactionsListViewModel.kt`):**

- Remove: `currentPage`, `lastPage`, `isLoadingPage`, `loadedTransactions`, `browseLoadJob`, `loadNextPage()`, `loadBrowsePage()`, `updateBrowseTransactions()`, `loadInitial()`. Remove `items`, `isLoading` and `isLoadingMore` from `PfmTransactionsListState`. Remove `PfmTransactionsListError.Empty` (emptiness now comes from load state).
- Keep: account loading (`loadAccount`, unmask, `handleUnmaskResult`), filter state (`applyFilters`, `filterByMonth`, `remove*Filter`, `applyInsightEntryFilters`), `refresh()`, `filteredTransactionCount`.
- Add `internal data class PfmTransactionsQuery(accountNo, accountKindUri, categoryIds, minAmount, maxAmount, dateFrom, dateTo)` and a `private val query = MutableStateFlow<PfmTransactionsQuery?>(null)`.
  - It is set after a successful unmask (this replaces `loadInitial`).
  - It is recomputed inside every filter or month change.
- Add:

```kotlin
@OptIn(ExperimentalCoroutinesApi::class)
val transactions: Flow<PagingData<PfmTransactionsListItem>> =
    query.filterNotNull()
        .flatMapLatest { pagerFor(it) }
        .cachedIn(viewModelScope)
```

- `pagerFor(q)` mirrors `TransactionListViewModel.pagerFor`:
  - `Pager(pageIndexedPagingConfig(pageSize = PAGE_SIZE)) { PageIndexedPagingSource(pageSize = PAGE_SIZE, firstPage = 1) { page -> loadPage(q, page) } }.flow.map { it.toListItems() }`.
  - `firstPage = 1` because the PFM API is 1-based. `PAGE_SIZE` stays 10.
- `loadPage(q, page)` (make it `internal` + `@VisibleForTesting`) calls `pfmTransactionsUseCase.getTransactions(...)` on `ioDispatcher` and maps the result:
  - `Success` maps to `UiState.Success(data.transactions)`.
  - `NoInternet` maps to `UiState.NoInternet`.
  - `Unauthorized` maps to `UiState.Unauthorized`.
  - `ServerError(code, message)` maps to `UiState.ServerError(code, message)`.
  - `MissingConfiguration` maps to `UiState.ServerError(message = "Missing PFM configuration")`.
  - Put this mapper in a new file `PfmTransactionsPaging.kt` in the same package as an `internal` function.
  - Side effect on a successful first page: update `filteredTransactionCount` in state using the same "only when a filter or month is active" rule as today (`totalCount` from `PfmTransactionsPage`).
- Section headers: replace `buildPfmTransactionsListItems` with `internal fun PagingData<PfmTransactionUiModel>.toPfmListItems(todayLabel, yesterdayLabel)`:
  - `.map { PfmTransactionsListItem.Transaction(it) }.insertSeparators { before, after -> ... }`.
  - Emit `SectionHeader(label)` when `after != null` and its label differs from `before`'s label (label logic copied from the current function: `PfmTransactionMapper.extractLocalDate` + `formatSectionHeader`).
  - Delete the now-unused `buildPfmTransactionsListItems`. Keep `PfmTransactionsListItem` and its `id` values.
- The last-page rule in `PageIndexedPagingSource` is `size < pageSize`. When the last page has exactly 10 rows, one extra request returns an empty page. This is acceptable; do not change the shared source for it.

**Adapter (`PfmTransactionsListAdapter.kt`):** change the base class to `PagingDataAdapter<PfmTransactionsListItem, RecyclerView.ViewHolder>(DiffCallback)`. `getItem(position)` is nullable, so return a safe view type or bind nothing for null.

**Fragment (`PfmTransactionsListFragment.kt`):**

- Delete the scroll listener, `LOAD_MORE_ITEM_THRESHOLD`, `renderContent`'s list handling, `footerAdapter.submit(...)`, and every call to `viewModel.loadNextPage()` and `viewModel.loadInitial(...)`.
- Build:
  - `loadStateAdapter = PagingLoadStateAdapter(onRetry = { listAdapter.retry() }, itemBackgroundRes = ...)`.
  - `concatAdapter = ConcatAdapter(config, headerAdapter, listAdapter, loadStateAdapter, cardFooterAdapter)`.
- In `observeState()` under `repeatOnLifecycle(STARTED)`, launch three collectors:
  - `viewModel.transactions.collectLatest(listAdapter::submitData)`
  - `listAdapter.loadStateFlow.collect { loadStates = it; renderChrome() }`
  - `viewModel.state.collect { accountState = it; renderFilterStatus(it); renderChrome() }`
- **Pure mapper.** Add `internal fun buildPfmListChromeUi(state, refresh, append, itemCount): PfmListChromeUi` in a new file `PfmTransactionsListChrome.kt`. It returns the header UI plus footer visibility, and is unit-testable without Android. Rules:
  - Account-level error (`state.error`) wins: `NoInternet`, `Generic`, or `Unauthorized` (Unauthorized means the caller ends the session).
  - `refresh is LoadState.Error`: read `(error as? PagingErrorThrowable)?.uiState` and map `NoInternet`, `Unauthorized` (end session), and everything else to `Generic`. Retry calls `listAdapter.refresh()` for paging errors, or `viewModel.loadAccount(force = true)` for account errors.
  - `append is LoadState.Error` with an `Unauthorized` uiState: end session (never show Retry for a 401).
  - `showListShimmer = refresh is Loading && itemCount == 0 && no error`. Also show the shimmer while `state.isLoadingAccount` and there are no items.
  - **Empty** = `refresh is NotLoading && refresh.endOfPaginationReached && itemCount == 0 && !state.isLoadingAccount && no error`. Gating on `endOfPaginationReached` matters: see the risk in section 5.
  - `hasListContinuation = itemCount > 0`.
  - Card footer visible when `itemCount > 0`. The note is shown when there are items and the append state is not Loading.
- **Refresh wiring.**
  - Swipe-to-refresh calls `viewModel.refresh(arrangementId)` and `listAdapter.refresh()`. Clear the spinner when `refresh !is Loading && !state.isLoadingAccount`.
  - The category-update result listener calls `listAdapter.refresh()` (replaces `viewModel.loadInitial(force = true)`).
- Keep `navigateToSearch()`, the filter sheet wiring, the month popup, and `renderFilterStatus` unchanged.

### 3.5 Phase E: Search screen to Paging 3

**ViewModel (`PfmTransactionsSearchViewModel.kt`):**

- Remove manual paging fields (`currentPage`, `lastPage`, `isLoadingPage`, `searchTransactions`, `loadMoreJob`), `loadNextPage`, `loadSearchPage`, `publishResults`, `resetResults`. `PfmTransactionsSearchState` keeps only `accountName` and `searchQuery`. Remove `PfmTransactionsSearchError`, or keep only what the UI still needs (likely nothing).
- Keep `onSearchQueryChanged(query)` (trim, set `searchQuery`, update state) and `SEARCH_DEBOUNCE_MS` (tests reference it).
- New pipeline (per rule 24; pagination is inside Paging, outside the debounce):

```kotlin
val transactions: Flow<PagingData<PfmTransactionsListItem>> =
    searchQuery
        .debounce { if (it.isBlank()) 0L else SEARCH_DEBOUNCE_MS }
        .distinctUntilChanged()
        .flatMapLatest { q ->
            if (q.isBlank()) flowOf(PagingData.empty()) else pagerFor(q)
        }
        .cachedIn(viewModelScope)
```

- `pagerFor(q)` and `loadPage(q, page)` follow the same design as the list ViewModel (`search = q`, fixed args: `categoryIds`, amounts, dates). Reuse `PfmTransactionsPaging.kt` (the `Result` to `UiState` mapper and the separator function) so nothing is duplicated between the two ViewModels.

**Fragment (`PfmTransactionsSearchFragment.kt`):**

- Delete the scroll listener, `LOAD_MORE_ITEM_THRESHOLD`, and the `render()` list, header and footer plumbing.
- Collect `viewModel.transactions` into `listAdapter.submitData` and `listAdapter.loadStateFlow` into a `buildPfmSearchChromeUi(...)` pure function in a new file `PfmTransactionsSearchChrome.kt`:
  - shimmer: `refresh is Loading && itemCount == 0`.
  - header error: `refresh is Error` mapped as in the list screen (NoInternet, Generic). Retry calls `listAdapter.retry()`. Unauthorized ends the session, including on an append error.
  - no-results: `refresh is NotLoading && refresh.endOfPaginationReached && itemCount == 0` and `searchQuery` is not blank. It drives `searchNoResultsContainer.isVisible`.
  - header visible: shimmer, or error, or `itemCount > 0`.
- Keep `state.searchQuery` for the clear button and `toolbar.title`.
- Keep the insets, keyboard and search-bar logic unchanged.

### 3.6 Phase F: tests

Add these. Use MockK, `runTest`, backtick names, and `MainCoroutineScopeRule` (already in `retail/src/test`). Follow `TransactionListPagingTest.kt` for the `asSnapshot` style.

- **Rewrite `PfmTransactionsSearchViewModelTest`** for the Paging API. Keep the same behaviours:
  - No API call before the debounce elapses, and only the final query is searched.
  - Blank query never calls the use case, and clearing does not wait for the debounce.
  - A stale result does not overwrite a newer query (`flatMapLatest`).
  - Empty page, `NoInternet`, `Unauthorized`, `ServerError` surface through the load state. `asSnapshot` throws on errors, so for these use a differ (`AsyncPagingDataDiffer` with test dispatchers, as in `upcoming-payments-journey/.../UpcomingPaymentsViewModelTest.kt`) or `asSnapshot(onError = ErrorRecovery.RETURN_CURRENT_LIST)` (see `TransactionListPagingTest`).
  - Add: page 2 is requested with `page = 2` and the same `search`.
- **New `PfmTransactionsListViewModelTest`:**
  - The pager starts only after the account and unmask succeed.
  - A filter or month change starts a new query and a page-1 load.
  - `filteredTransactionCount` is set only when a filter or month is active.
  - The second page is requested as `page = 2`.
  - `Unauthorized` and `NoInternet` map correctly (`loadPage` result).
  - Section headers: `Today`, `Yesterday` and other dates appear once per date change, and not again at a page boundary within the same date.
- **`PfmTransactionsPagingTest` (mapper):** all `PfmTransactionsUseCase.Result` variants map to the right `UiState`.
- **Chrome mapper tests** (`PfmTransactionsListChromeTest`, `PfmTransactionsSearchChromeTest`): shimmer, error, empty and Unauthorized branches, including `endOfPaginationReached` gating.
- **Adapter equality tests** (Robolectric if needed, as in `upcoming-payments-journey`): resubmitting an equal header UI causes no `notifyItemChanged`.
- **`PagingLoadStateAdapterTest`:** the new background parameter.

## 4. Verification (run and read the output; do not claim success from an exit code)

```powershell
./gradlew :core:util:testDebugUnitTest --tests "com.backbase.retail.core.util.paging.*"
./gradlew :retail:compileUatDebugKotlin
./gradlew :retail:testUatDebugUnitTest --tests "com.backbase.modelbank.retailbankingapp.journey.pfm.transactions.*"
./gradlew :retail:testUatDebugUnitTest --tests "com.backbase.modelbank.retailbankingapp.journey.cards.cardsmanagement.creditCard.transaction.*"
```

- Note: `--tests "*Pfm*"` matches nothing, so use the package filters above.
- Also run `:retail:lintUatDebug` if time allows, to check for hardcoded dimension warnings.
- **Manual device check** (say plainly if this could not be done):
  - The list shows the card with rounded top and bottom corners and no visible seam.
  - Row taps show a ripple.
  - Scrolling loads page 2 and shows the footer spinner.
  - Airplane mode during page 2 shows Retry in the footer, and Retry works.
  - Month and filter changes clear the old rows and show the shimmer.
  - Pull-to-refresh works.
  - Search: typing debounces, no "no results" flash while typing, and clearing the query resets the list.

## 5. Risks and things to verify (do not assume)

- **`PagingData.empty()` load state.** The plan relies on `PagingData.empty()` reporting `endOfPaginationReached = false` in Paging 3.2.1, while a real empty response reports `true`. Write a test that submits `PagingData.empty()` to the adapter and asserts this. If the assumption is wrong, expose an `activeQuery` value from the search ViewModel and gate "no results" on it instead.
- **Stale rows on filter change.** A newly submitted `PagingData` keeps the previous rows until its first page loads. If that looks wrong on device (old rows under the shimmer), emit `PagingData.empty()` first via `onStart` in `flatMapLatest`, or hide the list while `refresh is Loading`. Decide after seeing it on a device.
- **Visible change:** the load-more indicator changes from a shimmer row to the shared spinner. Call this out to the user.
- **Header change animation.** `notifyItemChanged(0)` with change animations on can flicker the account summary. Phase A disables them.
- **`getItem(position)` can be null** in `PagingDataAdapter` (placeholders are off through `pageIndexedPagingConfig`, so it should not be null in practice). Handle it defensively.
- **Pre-existing behaviour, to check:** Paging's prefetch distance (3) should fix the old bug where page 2 never loaded when page 1 did not fill the screen. Confirm on a tall or tablet screen.

## 6. Out of scope (mention only)

- The spending insight categories list, transaction detail, filter sheet and filter chips. `ConcatAdapter` or Paging is not appropriate there.
- Moving `appContext.getString` out of the ViewModels (`UiText`). Do not do this as a drive-by.
- Changing `PageIndexedPagingSource`'s end-of-list rule to use the API `lastPage` meta.

## 7. After implementation

- Update `.cursor/plans/concat-adapter-atlas.md` (status and the Paging 3 decision) and run `/remember save`.
- Run `/imprint` so the card-with-ConcatAdapter pattern lands in `.cursor/ui-registry.md`.
- Run the `4-axis-review` skill before declaring done (performance, security including the 401 paths, test gaps, dead code).
- Final summary should state what was verified, what was not (device checks), and the visible spinner change.