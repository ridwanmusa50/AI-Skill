---
name: Card Dashboard StateView
overview: "Split card-dashboard error UI: per-list StateView in `card_list_layout` for API errors; keep `fragment_card_dashboard` overlay StateView for NoInternet (either list) and empty-debit when credit cards are disabled."
todos:
  - id: layout-stateview
    content: Add StateView to card_list_layout.xml
    status: completed
  - id: fragment-routing
    content: Split global vs per-list StateView logic in CardDashboardFragment
    status: completed
  - id: verify
    content: Sanity-check visibility matrix; run CardDashboard unit tests if available
    status: completed
isProject: false
---

# Card Dashboard Dual StateView

## Problem

Today [`handleCardsResult`](retail/src/main/java/com/backbase/modelbank/retailbankingapp/journey/cards/cardsmanagement/dashboard/CardDashboardFragment.kt) treats **ServerError**, **NoInternet**, and **debit Empty** as one global overlay (`card_stateViewLayout`), which hides the whole swipe-refresh content — so a credit-list failure also wipes a successful debit list (and vice versa).

## Target behavior

```mermaid
flowchart TD
  results[Debit and credit Results]
  results --> noNet{Either NoInternet?}
  noNet -->|yes| globalNet[Show card_stateView NoInternet hide lists]
  noNet -->|no| emptyDebit{Debit Empty and credit disabled?}
  emptyDebit -->|yes| globalEmpty[Show card_stateView empty debit UI]
  emptyDebit -->|no| perSection[Keep swipe refresh visible]
  perSection --> serverErr[ServerError on a list]
  serverErr --> listState[That include StateView LoadingFailed]
  perSection --> success[Success Loading]
  success --> pager[Show that list ViewPager]
  perSection --> debitEmptyEnabled[Debit Empty and credit enabled]
  debitEmptyEnabled --> hideDebit[Hide debit section root]
```

| Condition | Where UI lives | Notes |
|-----------|----------------|-------|
| Debit **or** credit `NoInternet` | `card_stateView` / `card_stateViewLayout` | Hides swipe-refresh; retry refetches enabled lists |
| Debit `Empty` **and** `!isCreditCardShown` | Same global StateView | Existing empty-card custom state |
| Debit `Empty` **and** `isCreditCardShown` | No global overlay | Hide debit section only (credit/apply keep working) |
| Debit or credit `ServerError` | StateView inside that `card_list_layout` include | Other list stays visible |
| Success / Loading | Existing ViewPager / shimmer | Hide that section’s StateView |

**Assumption locked:** when credit is enabled and debit is empty, hide the debit section (do not show empty UI in-section). Matches “global empty only when credit disabled.”

## Files to change

1. [`retail/src/main/res/layout/card_list_layout.xml`](retail/src/main/res/layout/card_list_layout.xml) — add `StateView` (`card_list_stateView`), `visibility=gone`, margins `?spacerMedium`, below page indicator (title/desc stay).
2. [`retail/src/main/res/layout/fragment_card_dashboard.xml`](retail/src/main/res/layout/fragment_card_dashboard.xml) — no structural change required; keep existing `card_stateViewLayout` / `card_stateView`.
3. [`retail/src/main/java/.../dashboard/CardDashboardFragment.kt`](retail/src/main/java/com/backbase/modelbank/retailbankingapp/journey/cards/cardsmanagement/dashboard/CardDashboardFragment.kt) — split visibility + routing:
   - `updateGlobalStateVisibility()`: global overlay only for NoInternet (either) **or** (`debit Empty` && `!isCreditCardShown`).
   - `ServerError` / retry → `cardListStateView` on the active include (`cardDashboardScreenDebitCardLayout` / `…CreditCardLayout`), hide that include’s ViewPager + indicator; `onRetry` refetch **only that** list (Recommended) so the other list is not needlessly reloaded.
   - Debit `Empty` + credit enabled → hide debit `root`; clear global empty path.
   - Debit `Empty` + credit disabled → existing `setupToCustomState` on `cardStateView`.
   - On Success/Loading for a list → hide that list’s `cardListStateView`, restore pager visibility as today.
4. Tests — extend or add Fragment-scoped/ViewModel tests only if a focused unit path exists; otherwise document UI behavior as instrumented-gap. Prefer updating any existing dashboard fragment test if present; otherwise skip new Flaky UI test.

## Out of scope

- ViewModel / UseCase / Koin changes
- Credit empty → apply-card card (already correct)
- UI registry backlog / Request Physical Card work from memory

## Verification

- Manual: debit ServerError + credit Success → debit section error, credit cards visible
- Manual: either NoInternet → full-screen no-internet overlay
- Manual: `SHOW_CREDIT_CARDS` off + debit Empty → global empty debit UI
- `./gradlew :retail:testDevelopDebugUnitTest --tests "*CardDashboard*"` if tests exist / credentials available
