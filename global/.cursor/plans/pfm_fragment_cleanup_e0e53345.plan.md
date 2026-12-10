---
name: PFM Fragment Cleanup
overview: "Bring PfmSpendingInsightFragment, PfmTransactionsListFragment, and PfmTransactionsListAdapter in line with the PFM tile conventions: throttled onClick, binding.apply / scope functions, cleaner imports — without changing behavior or ViewModels."
todos:
  - id: insight-fragment
    content: "PfmSpendingInsightFragment: onClick, binding.apply, retry helper, account-resolution also"
    status: completed
  - id: transactions-fragment
    content: "PfmTransactionsListFragment: onClick, binding.apply where dense, LocalDate import"
    status: completed
  - id: transactions-adapter
    content: "PfmTransactionsListAdapter: import PfmTransactionUiModel, onClick, bind apply"
    status: completed
  - id: verify-compile
    content: Compile retail developDebugKotlin to confirm no regressions
    status: completed
isProject: false
---

# PFM Fragment / Adapter Style Cleanup

## Goal

Match the industry-standard cleanup already done on `PfmDashboardTile` / `CustomTransactionTile`: idiomatic Kotlin, Atlas UI conventions (`onClick`, `isVisible`, `binding.apply`), no behavior change.

## Scope (in)

Only these three files:

- [PfmSpendingInsightFragment.kt](retail/src/main/java/com/backbase/modelbank/retailbankingapp/journey/pfm/insight/PfmSpendingInsightFragment.kt)
- [PfmTransactionsListFragment.kt](retail/src/main/java/com/backbase/modelbank/retailbankingapp/journey/pfm/transactions/PfmTransactionsListFragment.kt)
- [PfmTransactionsListAdapter.kt](retail/src/main/java/com/backbase/modelbank/retailbankingapp/journey/pfm/transactions/PfmTransactionsListAdapter.kt)

## Scope (out)

- ViewModel / `UiState` migration
- Layout / string / nav changes
- Extracting shared month/period popup helper to `:core:*`
- Moving code to `:pfm` / `:pfm-journey`
- Bottom sheets, detail fragment, filter adapters

## Changes

### 1. Clicks → `onClick` (Atlas rule)

Replace `setOnClickListener` / `setNavigationOnClickListener` with `onClick` from `com.backbase.retail.core.util.ext` in both Fragments and the adapter row click.

Examples in insight: `viewAllButton`, tab buttons, month arrows, trend period/display buttons, toolbar back.
Examples in transactions: search chrome, month/filter buttons, toolbar back.
Adapter: `binding.root.onClick { onTransactionClick(item) }`.

Leave `ButtonGroup.QuickAction.onClick` assignments as-is (SDK API, not `View.setOnClickListener`).

### 2. Scope functions + `binding.apply`

- Group setup click wiring in `binding.apply { ... }` (and `trendsContent.apply` where useful).
- In render paths that touch many views, prefer `binding.apply` / nested `apply` instead of repeating `binding.` (same style as tile `show*` methods).
- Account resolution in insight: use `firstOrNull()?.also { ... }` (tile pattern) instead of separate `product` + blank check where it stays readable.
- Collapse `retryCategories` / `retryTrends` into one private `retry(fromTrends: Boolean)` (or shared `retryActiveSection()`) that branches on `pendingDashboardAccountResolution`.

### 3. Adapter cleanup

- Import `PfmTransactionUiModel` instead of FQCN in constructor / ViewHolder / `bind`.
- `bind` via `binding.apply { ... }`.
- Keep DiffUtil / Glide behavior identical; only structure imports/clicks/`apply`.

### 4. Small readability fixes (same files only)

- Transactions: `import java.time.LocalDate` instead of `java.time.LocalDate::ofEpochDay` FQCN in `readDateFilter`.
- Prefer early returns already present; do not rewrite render state machines.

## Verification

- Compile `:retail` developDebug Kotlin (or assembleSitDebug if locks are clear).
- No new unit tests required (Fragment/Adapter presentation-only; ViewModels unchanged).
- Manual smoke (if you run the app): insight tabs/month/trends clicks; transactions search/filter/month/row open detail.