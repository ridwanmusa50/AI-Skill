# Memory — MAINTENANCE_WINDOW + push notification routing (v1.3.5)

Last updated: 2026-10-08 01:19 (UTC+8)
Flavor tested: develop (unit tests)

## What was built

### Digital application — MAINTENANCE_WINDOW / cooling-off
- `digital-application/application/.../activeinteraction/ApplicationNotAvailableError.kt` — payload for maintenance dialog (resumeAt, windows)
- `digital-application/application/.../activeinteraction/ApplicationNotAvailableDialog.kt` — dialog UI
- `digital-application/application/.../productSelector/usecase/ProductSelectorUseCaseDefaultImpl.kt` — preserve `MAINTENANCE_WINDOW` `actionErrors` when cooling-off clears resume payload (so Continue/Apply still show dialog and do not call select-products)
- Product Selection Continue gate — show maintenance dialog even for status destinations
- `retail/.../domain/usecase/CardsManagementUseCase.kt` — `toMaintenanceGatePayload` (related maintenance gate)

### Push notification routing (aligned to prod v1.3.5 `64f7661d`)
- `retail/.../pushnotifications/routing/RetailPushNotificationRouter.kt` — `AccountsAndTransactionsStrategy`: non-empty `paymentOrderId` → Upcoming Payments details; else A&T with `id` + `destination = transaction-view`. `PAYMENT_VIEW` wired into same strategy alongside `ARRANGEMENT_VIEW` / `TRANSACTION_VIEW`.
- `retail/src/test/.../routing/AccountsAndTransactionsStrategyTest.kt` — updated for v1.3.5 branching
- `retail/src/test/.../routing/RetailPushNotificationRouterTest.kt` — asserts `PAYMENT_VIEW` uses `AccountsAndTransactionsStrategy`

## Decisions made

- **Routing rule (locked to prod):** presence of `paymentOrderId` decides payment details vs A&T — do **not** use `id == paymentOrderId` vs distinct ledger id split (that was tried then reverted).
- **Reference commit:** `64f7661d` (`NotificationNavigateRouting` / `navigateToAccountsAndTransactionsJourney` in old `app/` module).
- **Module:** routing stays in `:retail` pushnotifications package; maintenance dialog in `:digital-application:application`.
- **Tests:** JUnit 4 + MockK on `:retail` develop unit tests.

## Problems solved

- Cooling-off wiped `actionErrors` → maintenance dialog never showed / select-products was called → keep `MAINTENANCE_WINDOW` errors through cooling-off clear.
- Transaction-view push mis-routed after Product Led migration → restore v1.3.5 `paymentOrderId` empty check (any non-empty `paymentOrderId` → upcoming payment details).

## Current state

- ✅ Maintenance preserve + Continue gate implemented (prior in session)
- ✅ Push routing matches v1.3.5; unit tests green:
  `./gradlew :retail:testDevelopDebugUnitTest --tests "...AccountsAndTransactionsStrategyTest" --tests "...RetailPushNotificationRouterTest"`

## Next session starts with

Manual QA: tap a `transaction-view` push with `paymentOrderId` set → Upcoming Payments details; without `paymentOrderId` → A&T. Confirm product-selector Continue still shows maintenance dialog under cooling-off + `MAINTENANCE_WINDOW`.

## Open questions

- None locked — product may later want DuitNow ledger-id → A&T when `id ≠ paymentOrderId`; that would diverge from prod v1.3.5 and needs an explicit product decision.
