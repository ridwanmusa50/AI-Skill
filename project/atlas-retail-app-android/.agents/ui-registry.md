# UI registry — Atlas / BMMB

## Corner radius on a single side — `ViewExt.setCornerRadius`

File: `core/util/.../ext/ViewExt.kt`
Last updated: 2026-09-29

Use instead of shape XML when only top or bottom corners are rounded (cards, sheets, list rows).

| Need | API |
|------|-----|
| Solid fill, per-corner radii | `view.setCornerRadius(leftTopRadius, rightTopRadius, leftBottomRadius, rightBottomRadius, bgColor)` |
| Clickable row, same shape + ripple | `view.setCornerRadiusWithRipple(..., bgColor, rippleColor = colorControlHighlight)` |
| Radius value | `resources.getDimension(R.dimen.radius_medium)` (`R.attr.radiusMedium` does not resolve from `:retail`) |
| Fill color | resolved `@ColorInt`, e.g. `ContextCompat.getColor(ctx, R.color.backgrounds_mobile_surface_primary)` |

**Pattern notes:**
- Both helpers allocate drawables. Call from `onCreateViewHolder` or one-time setup, not per bind, unless the corner state actually changes.
- Do not add new `*_top` / `*_bottom` / `*_round` shape drawables. Existing ones still to migrate are listed under Backlog.
- Adopted by: `DialogUtils` bottom sheet, `CustomNavigationFragment`, `PfmSpendingCategoriesBottomSheet`, `PfmTransactionFilterBottomSheet`, PFM transactions card.

## PFM transactions card (ConcatAdapter)

File: `retail/.../journey/pfm/transactions/`
Screens: `fragment_pfm_transactions_list`, `fragment_pfm_transactions_search`
Last updated: 2026-09-29

**Composition:** single `RecyclerView` + `ConcatAdapter(isolateViewTypes=true)`:
header → `PagingDataAdapter` rows → `PagingLoadStateAdapter` → card footer

**Card surface**

| Piece | How |
|-------|-----|
| Surface color | `@color/backgrounds_mobile_surface_primary` |
| Corner radius | `@dimen/radius_medium` |
| Background applied via | `View.applyPfmTransactionsCardBackground(topRounded, bottomRounded, withRipple)` in `PfmTransactionsCardBackground.kt` (wraps `setCornerRadius*`) |
| Header | `topRounded = true`, `bottomRounded = !ui.hasListContinuation` |
| Rows | flat; `withRipple = true` for transaction rows, section header flat |
| Load-more row | `PagingLoadStateAdapter(onBindBackground = { it.applyPfmTransactionsCardBackground() })` |
| Footer | `bottomRounded = true`, applied once in `onCreateViewHolder` |
| Horizontal inset | `?spacerMedium` via `PfmTransactionsCardInsetDecoration` on list + load-state rows |

No `bg_pfm_transactions_card*` drawables exist any more. Layout roots for header/footer carry no `android:background`.

**Card continuity contract (do not break)**
- `hasListContinuation = hasItems || appendLoading || showListShimmer`. The header drops its bottom corners and the footer draws the card bottom whenever anything is shown below the header, including shimmer. Otherwise the card visibly "cuts" while reloading.
- `contentRecyclerView.itemAnimator = null` on both list and search. Paging + ConcatAdapter swap generations, and default remove/insert animations tear the card apart.
- Never submit `PagingData.empty()` in place of the real flow while loading. The pager never starts and the skeleton never clears. Drive the skeleton with `isLoadingTransactions` in chrome instead.
- Header/footer adapters compare a UI data class (`submit` returns early on equality). Only the account block is guarded by a bound-account check because it is expensive to rebuild.

**Search header thin top:** `topSpacer` height `?spacerSmall` when continuing into list; shimmer/state use `?spacerMedium` padding in XML (no hardcoded dp).

**Load more:** `:core:util` `PagingLoadStateAdapter(showEndOfList, onBindBackground, onRetry)`. `onBindBackground` is invoked with the item root in `onCreateViewHolder`. Not the old shimmer footer.

**System bars:** AppBar `applySystembarsInsetsOnMargin(isApplyingTop=true)`; `contentRecyclerView` `isApplyingBottom=true`.

## Backlog — components to fix

- `notifications-journey/.../ViewUtil.kt` `MaterialCardView.setCornerRadius` + `toCornerSize` → `ViewExt.setCornerRadius`. Blocked: module lacks a `:core:util` dependency (needs approval).
- `notifications-journey/.../drawable/round_corner_{top,bottom,all}_background.xml` (4 adapter delegates) → `setCornerRadius*` (same blocker).
- `upcoming_feature_top_round_background`, `identity_authentication_journey_welcome_back_screen_card_background`, `row_product_header` (digital-application + product-selector), `card_status_background` → verify usage as card/list background before migrating.
- `upcoming-payments-journey/.../PaymentsLoadStateAdapter` near-duplicates `:core:util` `PagingLoadStateAdapter` → extend the core one (end-of-list icon/hint) and migrate.
- PFM: the same NoInternet/Generic `showCustomError` block appears in list header, search header, detail fragment and filter sheet → one shared `StateView` helper.
- PFM: `insertSeparators` section labels (`formatSectionHeader`) hand-roll Today/Yesterday → `LocalDate.formatWithRelativeDateTime` in `:core:util`. Needs a decision on `d MMM yyyy` vs `dd MMM yyyy`.
- Unused view IDs (harmless): `searchLayout`, `searchBarCard` in both PFM fragment layouts; `transactionHistoryHeader`, `transactionHistoryTitle` in `item_pfm_transactions_list_header.xml`.

## Audit log

| Date | Scope | Result |
|------|-------|--------|
| 2026-09-29 | PFM transactions list/search + `:core:util` corner helper | Registry updated; 4-axis + simplify run; backlog above |
