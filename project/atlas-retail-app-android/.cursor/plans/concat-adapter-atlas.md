# ConcatAdapter — Atlas adoption plan

Status: **implemented for PFM list/search + Paging 3** (2026-09-29)  
Created: 2026-09-28  
Sources: [ConcatAdapter API](https://developer.android.com/reference/androidx/recyclerview/widget/ConcatAdapter), Jetpack RecyclerView guidance, Atlas PFM / card layouts

---

## What it is

`ConcatAdapter` presents **several adapters as one** to a single `RecyclerView`. Each child keeps its own `notify*` / `ListAdapter.submitList` / `PagingDataAdapter.submitData`.

| Config | Default | Atlas recommendation |
|--------|---------|----------------------|
| `isolateViewTypes` | `true` | Keep `true` so header/list/footer viewTypes never clash |
| `StableIdMode` | `NO_STABLE_IDS` | Prefer `NO_STABLE_IDS` unless every child uses stable ids consistently |

---

## PFM transactions list / search (shipped)

Shape:

```
ConcatAdapter(isolateViewTypes=true,
  headerAdapter,          // account / chrome / shimmer / error
  listAdapter,            // PagingDataAdapter + DiffUtil
  PagingLoadStateAdapter, // append spinner / retry (:core:util)
  cardFooterAdapter,      // card bottom corners + optional note
)
```

- ViewModels use `Pager` + `PageIndexedPagingSource` (`firstPage = 1`, page size 10) + `cachedIn`.
- Search: `debounce` → `distinctUntilChanged` → `flatMapLatest` → `Pager` (rule 24).
- Load-more indicator is the shared `PagingLoadStateAdapter` spinner (not the old shimmer row).
- Row background: `bg_pfm_transactions_card_row` (ripple over card middle).
- Header adapters use explicit UI data classes (no `onBoundExtras` lambda capture).

---

## Best use cases (use ConcatAdapter)

1. **Header + paginated list + footer** on one vertical scroll
2. **Multiple list sections** that update independently
3. **Replacing** `NestedScrollView` → inner non-recycling `RecyclerView`

## Do **not** use ConcatAdapter for

- ViewPager2 gesture conflicts
- Single homogeneous lists
- Forms / static detail / short category lists (spending insight)
