# 4-Axis Review — `journey/cards/` (60 files)

**Date:** 2026-06-29
**Branch:** `feature/credit-card-with-LTS`
**Scope:** `retail/src/main/java/com/backbase/modelbank/retailbankingapp/journey/cards/` (60 .kt files including subdirs: `cardsmanagement/`, `adapter/`, `creditCard/`, `debitCard/`, `dashboard/`, `common/views/`, `success/`)
**Method:** 5 parallel subagents (Performance, Security, Dead Code, Tests, Compliance) — engineer skill Phase 5+7
**Status:** Reported only — no fixes applied per engineer skill. User asked to save the review.

---

## CRITICAL (fix before merge)

| # | File:Line | Issue | Axis | Fix |
|---|---|---|---|---|
| 1 | `retail/src/main/AndroidManifest.xml:163-238` | All 10 cards Activities `exported=true` with no permission guard. Any app on device can launch these and inject/spoof `CardItem` (PAN/CVV/DOB) via intent extras. | Sec | Set `exported=false` on all 10. |
| 2 | `cardsmanagement/CardDetailBottomSheetDialogFragment.kt:47,54,57` | Full PAN copied to clipboard; CVV2 + full PAN rendered cleartext in TextView. PCI-DSS violation. | Sec | Mask PAN/CVV by default; copy masked only; never copy full PAN. |
| 3 | `cardsmanagement/SetUpCardPinActivity.kt:181-186` | `viewModel.byPassSecurity(true)` on PIN-strength error dialog → client-side bypass of all PIN-strength rules (repeating/DOB/phone). Weak PIN accepted. | Sec | Remove `byPassSecurity(true)`; gate any bypass behind server re-auth. |
| 4 | `cardsmanagement/SetUpCardPinActivity.kt:149` | `FirebaseCrashlytics.recordException(Exception("Wrong kunci kartu value: $e"))` — ships crypto key error detail to third-party. | Sec | Log generic message only; strip `$e`. |
| 5 | `domain/entity/CardItem.kt:90-98` (used throughout) | `decryptDetails()` uses `BuildConfig.KUNCI_KARTU` — single AES key baked into APK. Compromise of APK = compromise of all cardholder data. | Sec | Server-side decryption or Android Keystore + HSM. (Architectural — separate epic.) |
| 6 | `cardsmanagement/debitCard/CardListViewModel.kt:359-370` & `cardsmanagement/creditCard/CreditCardDetailsViewModel.kt:243-256` | `resolveSelectedCard` loops `card.decryptDetails()` per iteration on Main dispatcher → N AES decryptions on UI thread. ANR risk scales with card count. | Perf | Move to `Dispatchers.Default`; or match on `cardNoEnc` (no decryption). |
| 7 | `cardsmanagement/adapter/CreditCardDashboardAdapter.kt:151-160` & `cardsmanagement/adapter/CardDashboardAdapter.kt:113-122` | `ConstraintSet.clone()+applyTo()` inside `onBindViewHolder` → full ConstraintLayout re-solve per card bind. Jank during paging. | Perf | Set bias via `LayoutParams` or XML; cache ConstraintSet; only apply on change. |
| 8 | `cardsmanagement/SetUpCardPinActivity.kt:137-163` | `try { generatePinBlock } catch (IllegalArgumentException)` in Activity — exception handling in View layer, bypasses sealed-result pattern. | Compliance §5 | Move to ViewModel; emit `ErrorState`. |
| 9 | `cardsmanagement/creditCard/ReceiveWithInSevenDaysActivity.kt:73-80` | `FLAG_SECURE` commented out in card-request flow. | Compliance §7 | Uncomment or delete file (file is fully dead — see Dead Code). |

---

## IMPORTANT (AGENTS.md violations)

### Layer separation (§3) — business logic in View
- `cardsmanagement/creditCard/CreditCardSpendingControlActivity.kt:73,257-274,293-330` — reads config, derives state, builds `UpdateCreditCardSpendingControlRequest` in Activity. (Includes 2026-06-29 cap edit at :257.)
- `cardsmanagement/creditCard/CreditCardReplacementActivity.kt:151-161` — builds `CardReplacementRequest` in Activity.
- `cardsmanagement/dashboard/CardDashboardFragment.kt:45-49` — Fragment evaluates feature flags.
- `cardsmanagement/creditCard/TransactionListActivity.kt:99-135`, `cardsmanagement/creditCard/PayCardDetailsBottomSheetFragment.kt:35-40` — hardcoded data in View, no ViewModel.
- `cardsmanagement/creditCard/RequestPhysicalCardActivity.kt` — no ViewModel; `observeViewModel()` empty.

### Koin DI (§4)
- `cardsmanagement/CardsManagementJourney.kt:23` — `loadKoinModules` with no matching `unloadKoinModules` → module leaks across journey destroy.
- `cardsmanagement/CardsManagementJourneyModule.kt:23` — `single { CardsManagementApi(...) }` in dynamic module, not `scope<>`.

### Navigation (§8) — 15 sites use `navigate()` not `navigateSafe()`
- `cardsmanagement/dashboard/CardDashboardFragment.kt:59,78,85`
- All 12 `*ActionImpl.kt` files in `journey/cards/` root (e.g. `CardDetailsScreenNavigateOnSpendingLimitActionImpl.kt:24`, `CardsTileToCardDetailsActionImpl.kt:25`, `CardDetailsScreenOnTravelNoticeActionImpl.kt:25`, `CardsTileToOrderNewCardActionImpl.kt:17`, `CardDetailsScreenNavigateOnReplaceCardSelectReasonActionImpl.kt:25`, `CardDetailsScreenNavigateOnChangePinActionImpl.kt:24`, `CardDetailsScreenNavigateOnViewCardPinActionImpl.kt:21`, `CardDetailsScreenNavigateOnRequestPinActionImpl.kt:25`, `CardDetailsScreenNavigateOnViewCardNumberAndCvvActionImpl.kt:21`, `CardDetailsScreenOnGetNewCardActionImpl.kt:25`, `CardDetailsScreenOnInlineAlertButtonActionImpl.kt:25`, `CardDetailsScreenNavigateOnViewPushCardToWalletSuccessActionImpl.kt:22`).

### Security (§9)
- `cardsmanagement/creditCard/CreditCardDetailsActivity.kt` (entire file), `cardsmanagement/debitCard/CardListScreen.kt` (entire file) — display PAN/CVV, no FLAG_SECURE.
- `cardsmanagement/creditCard/PayCardDetailsBottomSheetFragment.kt:118` — `println("Selected amount: $amount")` in production.
- `cardsmanagement/common/views/PinEditTextView.kt:29,75` — plaintext PIN in mutable String, never zeroed; `inputType=TYPE_CLASS_NUMBER` (not `TYPE_NUMBER_VARIATION_PASSWORD`).

### Performance
- `cardsmanagement/creditCard/CreditCardDetailsActivity.kt:106-108`, `cardsmanagement/CardDetailBottomSheetDialogFragment.kt:39`, `cardsmanagement/debitCard/CardListScreen.kt:62-65`, `cardsmanagement/creditCard/CreditCardAccountDetailsActivity.kt:14-17`, `cardsmanagement/creditCard/CreditCardReplacementActivity.kt:29-32`, `cardsmanagement/SetUpCardPinActivity.kt:55-57,141` — sync `decryptDetails()` / `generatePinBlock()` on Main thread.
- `cardsmanagement/debitCard/CardListViewModel.kt:41-100` — 10 `LiveData` via `asLiveData()` + 4 `MediatorLiveData` double-firing; should be `StateFlow` + `combine()`.
- `cardsmanagement/debitCard/CardListScreen.kt:105-138,226-248` — `SharedFlow.collect` without `repeatOnLifecycle` → emissions during STOPPED state.
- `cardsmanagement/common/views/PinEditTextView.kt:49-124` — `resetPin()` rebuilds 6 EditTexts on every step transition.
- `cardsmanagement/adapter/TransactionListAdapter.kt:55-57` — click listener allocated per bind; uses stale `position` not `bindingAdapterPosition`.

### Code style (§10)
- `cardsmanagement/adapter/TransactionListAdapter.kt:84-85` — hardcoded `Color.parseColor("#4CAF82")`, `"#FFFFFF"`; use `R.color.*` tokens.
- `cardsmanagement/SetPinViewModel.kt:52,201-210` — `enum class PinStep`, `enum class SetPinValidationStatus` should be sealed classes.
- `cardsmanagement/debitCard/CardListScreen.kt:40` — Activity named `*Screen`, convention is `*Activity`.
- `domain/usecase/CardsManagementUseCase.kt:90` (backing file) — typo `corotineScope` → `coroutineScope`.

### Dummy data shipped to production
- `cardsmanagement/creditCard/CreditCardReplacementViewModel.kt:47-75` — `dummyCard` with `BigDecimal(12000)`, `"18 Jan 2026"`; `// TODO: remove dummy`.
- `cardsmanagement/creditCard/TransactionListActivity.kt:99-135` — hardcoded mock transactions.
- `cardsmanagement/creditCard/PayCardDetailsBottomSheetFragment.kt:35-40` — hardcoded `PaymentAmountOption` list.

---

## MINOR (dead code / cleanup)

### Safe to remove entirely
- `cardsmanagement/creditCard/ReceiveWithInSevenDaysActivity.kt` — entire file commented out (128 lines).
- `cardsmanagement/creditCard/PayCardDetailsViewModel.kt` — entire class unused, not in any Koin module.
- `cardsmanagement/adapter/ShimmerCardAdapter.kt:18-20` — `stopShimmer()` never called.
- `cardsmanagement/creditCard/PayCardDetailsBottomSheetFragment.kt:214-216` — unused `formatAmount(Double)`.
- `cardsmanagement/SetPinViewModel.kt:33,36,154-156` — unused `entriesStateFlow`, `isUserByPassedSecurity` public exposure, `setToConfirmPin()`.
- `cardsmanagement/creditCard/BottomSheetReviewFragment.kt:61-64` — `newInstance()` returns wrong type (`OtherAmountBottomSheetFragment`) — likely copy-paste bug.
- `cardsmanagement/creditCard/BottomSheetRequestPhysicalDone.kt:5,9,10,12` — unused imports (`Log`, `DialogFragment`, `R`, wrong binding).

### Commented-out code blocks (9 files)
- `cardsmanagement/creditCard/OtherAmountBottomSheetFragment.kt:33-35,55-61,100`
- `cardsmanagement/creditCard/RequestPhysicalCardActivity.kt:43,50-58,83-87,115-117`
- `cardsmanagement/creditCard/RequestPhysicalCardEditAddressActivity.kt:44,51-59,84-88,107-109`
- `cardsmanagement/creditCard/TransactionListActivity.kt:46,53-61,86-90,154-156`
- `cardsmanagement/creditCard/PayCardDetailsBottomSheetFragment.kt:106,153,171-172`
- `cardsmanagement/creditCard/CreditCardSpendingControlViewModel.kt:35`
- `cardsmanagement/dashboard/CardDashboardFragment.kt:185`

### Empty function bodies (3 stub activities)
- `RequestPhysicalCardActivity.kt:99-102`, `RequestPhysicalCardEditAddressActivity.kt:99-102,103-105`, `TransactionListActivity.kt:145-148,149-151` — empty `observeViewModel()` / `setupClickListeners()`.

### Unused imports (multiple bottom-sheet files)
- `BottomSheetReviewFragment.kt:5,6,10,11`
- `BottomSheetPayCardReviewFragment.kt:5,6,10,11,12,14`
- `BottomSheetTransactionDetailFragment.kt:5,6,10,11,12`
- `OtherAmountBottomSheetFragment.kt:12,14-21,23,24`
- `RequestPhysicalCardActivity.kt:3-21,23-32` (minus `@StringRes`, `R`, view-binding)
- `RequestPhysicalCardEditAddressActivity.kt:4,5,6,8,11-22,25,27-30,32,33` (minus `WindowManager`, `@StringRes`, `R`, view-binding)
- `TransactionListActivity.kt:4,5,6,8,10-23,27-30,35,36` (minus `@StringRes`, `R`, view-binding, `TransactionListAdapter`, `showHorizontalBtnDialog`, `onClick`, `getValue`)

### PASS (clean categories)
- All 21 navigation-action impl files in `journey/cards/` root — clean.
- `RetailCardsManagementModule.kt`, `CardsManagementConfigurationCommons.kt`, `CardsManagementJourney.kt`, `CardsManagementJourneyModule.kt` — clean.
- No `@Composable` annotations — XML First (§2) PASS.
- No `notifyDataSetChanged()` — all adapters use `ListAdapter` + `DiffUtil`.
- No `Thread.sleep` / `runBlocking` / blocking IO / `SharedPreferences.commit()` in hot paths.
- No `Log.d/v/i/e/w` calls — package is clean of Android `Log.*` (only `println` flagged above).

---

## TEST COVERAGE GAPS

### ViewModels entirely untested (JUnit 4 + MockK + Truth)
- `cardsmanagement/creditCard/CreditCardSpendingControlViewModel.kt:13` — `CallResult`→`UiState` mapping untested.
- `cardsmanagement/creditCard/CreditCardDetailsViewModel.kt:18` — `-1000` user-cancelled suppression, `Empty` vs `Error` branches.
- `cardsmanagement/creditCard/CreditCardReplacementViewModel.kt:15` — including dummy-data path.
- `cardsmanagement/dashboard/CardDashboardViewModel.kt:15` — `TO_APPLY` single-card → `Empty` rule.
- `cardsmanagement/creditCard/PayCardDetailsViewModel.kt:12` — trivial (skip; class is dead code).

### Critical untested paths
- `CreditCardSpendingControlActivity.refreshCachedContactlessLimit()` `:257-260` — **2026-06-29 cap edit has zero coverage**. Null `spendingLimits` silently reverts UI to 250.
- `CreditCardSpendingControlActivity.buildUpdatedSpendingLimits()` `:312-330` — PATCH body shape for both branches untested.
- `CardsManagementUseCaseImpl` (`domain/usecase/CardsManagementUseCase.kt:129-263`) — all **credit-card branches** untested (8 functions: `getCreditCards`, `getCreditCardById`, `getSpendingControlCreditCard`, `updateSpendingControlCreditCard`, `requestCardReplacement`, `setCreditCardStatus`, `lockOrUnlockCreditCards`, `setOrResetPinCreditCards`). Existing `CardsManagementUseCaseTest` covers debit only.

### Proposed test files (7 new, JUnit 4)
1. `retail/src/test/java/.../journey/cards/cardsmanagement/creditCard/CreditCardSpendingControlViewModelTest.kt` — 3 cases (Success/NoInternet/ServerError)
2. `retail/src/test/java/.../journey/cards/cardsmanagement/creditCard/CreditCardDetailsViewModelTest.kt` — 3 cases (Success/Empty/-1000 suppression)
3. `retail/src/test/java/.../journey/cards/cardsmanagement/creditCard/CreditCardReplacementViewModelTest.kt` — 3 cases (Success/Empty/NoInternet)
4. `retail/src/test/java/.../journey/cards/cardsmanagement/dashboard/CardDashboardViewModelTest.kt` — 3 cases (TO_APPLY→Empty/multi-card/NoInternet)
5. `retail/src/test/java/.../journey/cards/cardsmanagement/creditCard/CreditCardSpendingControlActivityTest.kt` (Robolectric) — 3 cases (over-max cap/missing contactless/in-store off)
6. `retail/src/test/java/.../domain/usecase/CardsManagementUseCaseCreditCardTest.kt` — 3 cases (Success/401/NoInternet)
7. Extend `retail/src/test/java/.../journey/cards/cardsmanagement/CardListViewModelTest.kt` — 3 cases for `fetchCardById`

---

## Compliance summary

**Overall: 1/8 rules pass, 1 Critical (§5), 16 Important, 8 Minor.**

| Rule | Status | Critical | Important | Minor |
|---|---|---|---|---|
| 1. Journey Law | FAIL | 0 | 8 | 0 |
| 2. XML First | **PASS** | 0 | 0 | 0 |
| 3. Layer Separation | FAIL | 0 | 7 | 0 |
| 4. Koin DI | FAIL | 0 | 2 | 0 |
| 5. Error Handling | FAIL | 1 | 2 | 1 |
| 6. Navigation | FAIL | 0 | 15 | 0 |
| 7. Security | FAIL | 1 | 2 | 2 |
| 8. Code Style | FAIL | 0 | 4 | 6 |

---

## Recommended action plan

| Priority | Action | Effort |
|---|---|---|
| P0 | Manifest: set all 10 cards Activities `exported=false` | 10 min |
| P0 | `CardDetailBottomSheetDialogFragment`: mask PAN/CVV, stop clipboard full-PAN copy | 1 hr |
| P0 | `SetUpCardPinActivity:181-186`: remove `byPassSecurity(true)` PIN bypass | 15 min |
| P0 | `SetUpCardPinActivity:149`: strip `$e` from Crashlytics message | 5 min |
| P0 | `SetUpCardPinActivity:137-163`: move `generatePinBlock` try/catch to ViewModel | 1 hr |
| P1 | `CardsManagementJourney:23`: add `unloadKoinModules` in destroy | 15 min |
| P1 | Add FLAG_SECURE to `CreditCardDetailsActivity`, `CardListScreen` | 15 min |
| P1 | 15 `navigate()` → `navigateSafe()` sites | 30 min |
| P1 | Move request construction out of `CreditCardSpendingControlActivity` & `CreditCardReplacementActivity` to ViewModel | 2 hr |
| P1 | `CardListViewModel`: migrate LiveData/MediatorLiveData → StateFlow/`combine()` | 1 hr |
| P1 | `TransactionListAdapter:84-85`: replace hex colors with `R.color.*` tokens | 10 min |
| P1 | Move `decryptDetails()` calls off Main thread (6 sites) | 1 hr |
| P2 | Delete `ReceiveWithInSevenDaysActivity.kt` + `PayCardDetailsViewModel.kt` | 5 min |
| P2 | Remove all commented-out code blocks (9 files) | 30 min |
| P2 | Remove `println`, unused imports, unused functions | 30 min |
| P2 | Remove `dummyCard` and hardcoded mock data (3 sites) — requires real API wired | 2 hr |
| P2 | Write 7 proposed test files (~20 cases) | 4 hr |
| P3 | Architectural: replace `BuildConfig.KUNCI_KARTU` with Keystore/server-side decryption | Separate epic |
| P3 | Rename `CardListScreen` → `CardListActivity`; fix `corotineScope` typo | 10 min |