# 4-Axis + Compliance Review — `journey/cards/cardsmanagement/creditCard/` (20 files)

**Date:** 2026-06-29
**Branch:** `feature/credit-card-with-LTS`
**Scope:** `retail/src/main/java/com/backbase/modelbank/retailbankingapp/journey/cards/cardsmanagement/creditCard/` (20 .kt files)
**Method:** 5 parallel subagents (Performance, Security, Dead Code, Tests, Compliance) — engineer skill Phase 5+7
**Status:** Reported only — no fixes applied. User asked to save the review.

---

## CRITICAL (fix before merge)

| # | File:Line | Issue | Axis | Fix |
|---|---|---|---|---|
| 1 | `retail/src/main/AndroidManifest.xml:179-208, 219-238` | **7 credit-card Activities are `exported="true"`** with no permission guard. Any 3rd-party app can launch them with a crafted `Intent` containing a victim's `CardItem`/`CreditCardSpendingControlResponse` (with `cardNoEnc`, `cvv2Enc`). Cross-account IDOR: trigger card replacement (`CreditCardReplacementActivity.kt:156`) or spending-control writes (`CreditCardSpendingControlActivity.kt:97`) on cards the caller never authenticated for. PCI-DSS violation. | Sec | Set `android:exported="false"` on all 7 Activities. They are only launched internally via `startActivity(Intent(...))`. |
| 2 | `CreditCardDetailsActivity.kt` (entire class — renders PAN at `:243`, CVV at `:245`) | **No `FLAG_SECURE`** on screen rendering PAN + CVV. PCI-DSS Req 3.2.2 forbids storing/displaying CVV post-authorization. | Sec | Add `window.setFlags(FLAG_SECURE, FLAG_SECURE)` in `onResume` and clear in `onPause` (mirror `TransactionListActivity.kt:71-82`). Better: never render full PAN/CVV — show masked PAN only, require re-auth to reveal CVV. |
| 3 | `CreditCardAccountDetailsActivity.kt:12-62` | Exports account number, credit limit, outstanding/statement balances with **no `FLAG_SECURE`**. Sensitive financial data is screen-recordable. | Sec | `exported="false"` (manifest) + `FLAG_SECURE`. |
| 4 | `CreditCardReplacementActivity.kt:27-162` | Exports `selectedCard!!.cardNoEnc` (`:156`) to replacement API, no `FLAG_SECURE`. `!!` on a Parcelable extra from exported Activity → NPE crash (DoS) when extra is missing. | Sec | `exported="false"`, `FLAG_SECURE`, replace `!!` with null-check + `finish()`. |
| 5 | `CreditCardSpendingControlActivity.kt:49-53` | `requireNotNull(intent.getParcelableExtraCompat(SPENDING_CONTROL_RESPONSE))` on exported Activity → `IllegalStateException` (DoS) when missing. When supplied, `createRequest()` (`:293-310`) writes spending-control changes using attacker-supplied `spendingControl.cardNoEnc` (`:305`) — cross-card authorization bypass. No `FLAG_SECURE`. | Sec | `exported="false"`, validate `cardNoEnc` against authenticated session, `FLAG_SECURE`, replace `requireNotNull` with null-safe `finish()`. |
| 6 | `CreditCardDetailsViewModel.kt:243-256` | `resolveSelectedCard` decrypts **every** card in the wallet and compares by **CVV2 as plaintext equality key** — repeatedly materializes all PANs+CVVs in memory on every `fetchCards()`. PCI-DSS Req 3.2.2 violation. | Sec | Match on non-sensitive token (card id / `cardNoEnc` only — never decrypt CVV). |
| 7 | `CreditCardDetailsViewModel.kt:250-255` | `resolveSelectedCard` runs `card.decryptDetails()` (3× AES-GCM) per card in `firstOrNull {}` loop on **Main dispatcher**. N+1 crypto on UI thread → ANR risk. | Perf | Move to `Dispatchers.Default`; cache decrypted card. |
| 8 | `CreditCardAccountDetailsActivity.kt:14-17` & `CreditCardDetailsActivity.kt:106-108` & `CreditCardReplacementActivity.kt:29-32` | `decryptDetails()` (3× AES-GCM) called synchronously on Main thread during `onCreate`/`initView`/`setupListeners`. ANR risk on slow devices. | Perf | Defer crypto to `Dispatchers.Default` and render after it completes. |
| 9 | `CreditCardReplacementViewModel.kt:48-74` | On `Success`, the real card is **discarded** and a hardcoded `dummyCard` with fabricated values (`creditLimit=BigDecimal(12000)`, `availableLimit=BigDecimal(11099.44)`, `statementBalance=BigDecimal(900.56)`, `statementDate="18 Jan 2026"`, etc.) is emitted as `UiState.Success(dummyCard)`. Production users see fabricated cardholder data after replacement. | Compl §5 | Remove the `dummyCard` block; emit `UiState.Success(card)` directly. |
| 10 | `CardsManagementJourney.kt:23` | `loadKoinModules(listOf(cardsManagementJourneyModule))` in `onCreate` with **no matching `unloadKoinModules`** in `onDestroy`. Every journey re-entry reloads the module on top of the previous one → `NoBeanDefFoundException`/duplicate definitions. Violates AGENTS.md §4 CRITICAL. | Compl §4 | Add `override fun onDestroy() { super.onDestroy(); unloadKoinModules(listOf(cardsManagementJourneyModule)) }`. |
| 11 | `PayCardDetailsBottomSheetFragment.kt:118` | `println("Selected amount: $amount")` writes payment amount to logcat in production. AGENTS.md §9: "Do not log sensitive data". | Compl §7 | Remove the `println`. |
| 12 | `PayCardDetailsViewModel.kt:12-41` | Orphaned ViewModel — **never registered in any Koin module**, **never used by any View** (verified via grep). Also exposes `MutableStateFlow` publicly. | Compl §3 | Either delete (dead code) or register in Koin, fix `_state`/`state` pattern, and wire a UseCase. |
| 13 | `TransactionListActivity.kt:99-130` | 6 mock `TransactionListItem` records with merchant names, dates, amounts hardcoded directly inside `initView()`. Business/data logic in the View layer. Violates AGENTS.md §1. | Compl §1 | Move transaction fetching into a `TransactionListViewModel` + UseCase. |

---

## IMPORTANT (AGENTS.md violations — should fix)

### Security (§9)

- `CreditCardSpendingControlActivity.kt`, `CreditCardReplacementActivity.kt`, `CreditCardAccountDetailsActivity.kt` — display card data/financial PII, **no `FLAG_SECURE`**.
- `CreditCardDetailsActivity.kt:155-158, 326-336, 354-358` — passes full `CardItem` (with `cvv2` in plaintext Parcelable) via `putExtra` to other Activities. Never put `cvv2` in an `Intent`.
- `BottomSheetTransactionDetailFragment.kt:126-139` — `shareAsText()` exfiltrates full reference number + account number via `Intent.ACTION_SEND`. Redact to masked form before sharing.
- `AndroidManifest.xml:14-15` — `WRITE_EXTERNAL_STORAGE`/`READ_EXTERNAL_STORAGE` declared without `maxSdkVersion="28"`. FileProvider over `cacheDir` doesn't need them.
- `CreditCardSpendingControlActivity.kt:38-40` — hardcoded limits `MIN_LIMIT=250f`, `DEFAULT_MAX_LIMIT=1000f`, `STEP=50f`. Enforce server-side; client values should only be UI hints.

### Performance

- `OtherAmountBottomSheetFragment.kt:39-56` — `afterTextChanged` runs per-keystroke: filter→padStart→toLongOrNull→`String.format`→setText→setSelection. ~3-4 short-lived strings allocated per keystroke. Format on focus loss instead.
- `PayCardDetailsBottomSheetFragment.kt:70-98` — `bindAmountOptions` does O(M·N) nested scan (`amountOptions.forEach { options.find { } }`). Small N but builds `Map<PaymentAmountType, PaymentAmountOption>` once for O(1).
- `TransactionListActivity.kt:99-139` — hardcoded dummy list built inline in `initView()` on every Activity creation. No API, no pagination, no ViewModel.
- `CreditCardDetailsViewModel.kt:39` — `cardItems: MutableList<CardItem>` mutated via `clear()`+`addAll()`; not thread-safe under concurrent `fetchCards` (e.g. spamming pull-to-refresh). Also appears unread (dead state).

### Dead code

- `ReceiveWithInSevenDaysActivity.kt:1-128` — entire file is commented out. Safe to delete.
- `PayCardDetailsViewModel.kt:3-40` — entire class dead: unused imports, `paymentOptions` never written/collected, `setAmount` never called, commented-out `fetchPaymentDetails`/`observePaymentOptions` blocks.
- `PayCardDetailsBottomSheetFragment.kt:106, 153, 171-172, 174-193, 214-216` — commented-out code, empty `initViews()`, unused `showNoInterNetConnection()`/`isOnline()` pair, dead `formatAmount(Double)` private fn (also duplicates `utils.ext.formatAmount`).
- `RequestPhysicalCardActivity.kt`, `RequestPhysicalCardEditAddressActivity.kt`, `TransactionListActivity.kt` — ~20 unused imports each + commented-out properties + empty `observeViewModel()`/`setupClickListeners()` + unused public `showErrorMessage()` (duplicated 3×).
- `CreditCardReplacementViewModel.kt:8` — unused import `kotlinx.coroutines.delay`.
- `CreditCardSpendingControlViewModel.kt:35` — commented-out duplicate function signature.
- `BottomSheetRequestPhysicalDone.kt:5,9,10,12,14` — 5 unused imports.
- `OtherAmountBottomSheetFragment.kt:80-84` — `newInstance()` is dead (caller uses `OtherAmountBottomSheetFragment()` directly).
- `CreditCardDetailsActivity.kt:166-168` — empty `onClick {}` on `shimmerQuickAction1`.
- `CreditCardDetailsViewModel.kt:33-35` — `setAmount(value: Double)` public, never called; `amount`/`_amount` StateFlow effectively unobserved (only collector is in dead `observeViewModel()`).
- **Duplicates**: `dismissAllBottomSheets()` in 2 files (`BottomSheetPayCardReviewFragment.kt:72`, `BottomSheetRequestPhysicalDone.kt:68`); `showErrorMessage()` in 3 files (`TransactionListActivity.kt:155`, `RequestPhysicalCardActivity.kt:119`, `RequestPhysicalCardEditAddressActivity.kt:111`); `onStart()` bottom-sheet full-height pattern in 5 files (extract to shared base/extension).

### Tests

- **0/20 files have tests** — entire `creditCard/` subfolder has no test coverage at `src/test/` or `src/androidTest/`. All 5 ViewModels + critical Activity logic + currency formatter + Parcelable model are entirely untested.
- **Most critical untested paths** (per coverage review):
  - `TransactionDetailViewModel.exportPayment()` — `CallResult` → `State` mapping (P0)
  - `CreditCardSpendingControlViewModel.updateCreditCardSpendingControl()` — 4-branch `CallResult` → `UiState` (P0)
  - `CreditCardSpendingControlActivity.refreshCachedContactlessLimit()` — recently-edited cap logic (P0)
  - `CreditCardSpendingControlActivity.buildUpdatedSpendingLimits()` — PATCH body shape (P0)
  - `CreditCardDetailsViewModel.fetchCards()`/`fetchCardById()` — incl. `-1000` user-cancelled suppression (P0)
  - `CreditCardReplacementViewModel.requestCardReplacement()` — incl. dummyCard path (P0)
  - `OtherAmountBottomSheetFragment` currency formatter + IME_ACTION_DONE amount calc (P0)
  - `TransactionListAdapter.Transaction` `@Parcelize` round-trip (P0)

### Compliance §3 (Layer separation)

- `PayCardDetailsBottomSheetFragment.kt:32-34` — binds `CreditCardDetailsViewModel` (parent's VM) via `by viewModels(ownerProducer = { requireParentFragment() })` and only collects `viewModel.amount`. The proper `PayCardDetailsViewModel` is unused. View bound to wrong VM.
- `TransactionListActivity.kt:57` — `private val viewModel: SetPinViewModel by inject()` is commented out. Screen has no ViewModel at all.
- `RequestPhysicalCardActivity.kt:54` & `RequestPhysicalCardEditAddressActivity.kt:55` — commented-out ViewModel declarations; `observeViewModel()` empty stubs.

### Compliance §4 (Koin)

- `CardsManagementJourneyModule.kt:24-33` — `CardsManagementApi` declared as `single { }` in dynamically-loaded module. Persists for app lifetime even after journey is destroyed — contradicts "dynamic load/unload".
- `CardsManagementJourneyModule.kt:40-42` — `CardsManagementUseCase` factory persists for app lifetime via the global module.

### Compliance §10 (Code style)

- `PayCardDetailsViewModel.kt:3-4` — imports `LiveData`/`MutableLiveData` but uses `StateFlow`; the LiveData imports are dead. No sealed `UiState` (inconsistent with siblings).
- `CreditCardSpendingControlViewModel.kt:15-27`, `CreditCardReplacementViewModel.kt:17-28`, `CreditCardDetailsViewModel.kt:20-29` use `sealed interface UiState`; `TransactionDetailViewModel.kt:50` uses `sealed class State`. Inconsistent — align on one style project-wide.
- `CreditCardReplacementViewModel.kt:48-74` — 27-line inline `CardItem` construction for dummy data; should be a mapper or removed.
- `CreditCardDetailsActivity.kt:234, 393, 398` — inline `"RM "` prefix hardcoded; use `getString(R.string.rm, ...)` as done in `CreditCardAccountDetailsActivity.kt:31`.

---

## MINOR

- `PayCardDetailsBottomSheetFragment.kt:35-40` — `val res = listOf(...)` public hardcoded `PaymentAmountOption` amounts.
- `PayCardDetailsBottomSheetFragment.kt:103-104` — empty when-branches `STATEMENT_BALANCE -> {}` / `OUTSTANDING_BALANCE -> {}` (intentional no-ops? product review).
- `CreditCardSpendingControlActivity.kt:45-47` — `KoinJavaComponent.getKoin().get<ConfigurationHelper>()` — use Kotlin `by inject()` for consistency.
- `CreditCardSpendingControlActivity.kt:184` — `String.format(Locale.US, "%,d", maximumContactlessLimit)` allocates `Formatter` on every `renderMainUI()`; cache.
- `CreditCardSpendingControlActivity.kt:101-104` — `CompoundButton.OnCheckedChangeListener` allocated inline; hoist to `private val`.
- `BottomSheetRequestPhysicalDone.kt:5` — unused `import android.util.Log`.
- `BottomSheetPayCardReviewFragment.kt:75` — `runCatching { it.dismissAllowingStateLoss() }` swallows all exceptions silently.
- `CreditCardDetailsViewModel.kt:62-65` — `currentSelectedCard` (with PAN/CVV) held in VM memory for Activity lifetime; null out after use.
- `CreditCardDetailsViewModel.kt:117-119, 150-153, 182-185` — magic number `-1000` should be `ErrorCodes.USER_ABORTED_OPERATION.code`.
- `filepaths.xml:3-14` — FileProvider exposes broader paths than needed (`shareFile()` only uses `cacheDir`); restrict to `cache-path`.

---

## Compliance summary

**Overall: 2/8 rules pass, 6 Critical, 11 Important, 9 Minor.**

| # | Rule | Verdict | Critical | Important | Minor |
|---|---|---|---|---|---|
| 1 | Journey Law | **FAIL** | 1 | 4 | 2 |
| 2 | XML First | **PASS** | 0 | 0 | 0 |
| 3 | Layer Separation MVVM | **FAIL** | 1 | 3 | 1 |
| 4 | Koin DI | **FAIL** | 1 | 2 | 2 |
| 5 | CallResult Error Handling | **FAIL** | 1 | 0 | 2 |
| 6 | Navigation `navigateSafe` | **PASS** | 0 | 0 | 0 |
| 7 | Security | **FAIL** | 2 | 3 | 1 |
| 8 | Code Style & Design Tokens | **FAIL** | 0 | 2 | 3 |

---

## Recommended action plan

| Priority | Action | Effort |
|---|---|---|
| P0 | Manifest: set 7 credit-card Activities `exported="false"` | 10 min |
| P0 | Add `FLAG_SECURE` to `CreditCardDetailsActivity`, `CreditCardAccountDetailsActivity`, `CreditCardReplacementActivity`, `CreditCardSpendingControlActivity` | 20 min |
| P0 | Remove `println` at `PayCardDetailsBottomSheetFragment.kt:118` | 1 min |
| P0 | `CardsManagementJourney:23` — add `unloadKoinModules` in `onDestroy` | 5 min |
| P0 | Remove `dummyCard` block in `CreditCardReplacementViewModel.kt:48-74`; emit real card | 30 min (verify API returns data) |
| P0 | `resolveSelectedCard` — match on `cardNoEnc` not decrypted CVV; move to `Dispatchers.Default` | 1 hr |
| P0 | Delete `PayCardDetailsViewModel.kt` (orphaned) | 2 min |
| P0 | Delete `ReceiveWithInSevenDaysActivity.kt` (entirely commented out) | 2 min |
| P1 | Move `decryptDetails()` calls off Main thread (3 Activities) | 1 hr |
| P1 | Null-safe handling for `cardNoEnc`/`SPENDING_CONTROL_RESPONSE` extras (replace `!!`/`requireNotNull`) | 30 min |
| P1 | Redact account number in `BottomSheetTransactionDetailFragment.shareAsText()` | 15 min |
| P1 | Replace `-1000` with `ErrorCodes.USER_ABORTED_OPERATION.code` | 15 min |
| P1 | `BottomSheetTransactionDetailFragment.kt:62` — mask `tvAccountNumber` before display | 15 min |
| P2 | Delete `PayCardDetailsViewModel.kt`, `ReceiveWithInSevenDaysActivity.kt` | 5 min |
| P2 | Remove commented-out code (8 files), unused imports (3 stub Activities) | 1 hr |
| P2 | Move `OtherAmountBottomSheetFragment.afterTextChanged` formatting to focus loss | 30 min |
| P2 | `TransactionListActivity.kt:99-130` — replace dummy data with `TransactionListViewModel` + API | 2 hr |
| P2 | `PayCardDetailsBottomSheetFragment.kt` — wire `paymentOptions` to real VM or remove `res` | 1 hr |
| P2 | Extract shared `dismissAllBottomSheets()` + `showErrorMessage()` + `onStart()` bottom-sheet pattern | 1 hr |
| P2 | Write 7 proposed test files (~30 cases) per coverage review | 6 hr |
| P3 | Architectural: replace `BuildConfig.KUNCI_KARTU` with Keystore/server-side decryption | Separate epic |
| P3 | Align sealed `interface` vs `class` style; use `R.string.rm` instead of hardcoded `"RM "` prefix | 30 min |
| P3 | `filepaths.xml` — restrict to `cache-path` only | 10 min |

---

## UI Compliance Audit (`/imprint audit`) — layouts referenced by `creditCard/` Kotlin

Per AGENTS.md §10: "UI: use design tokens from `:core:ui` (`@color/`, `@dimen/`, `@style/`) — no hardcoded hex values" and "All strings that use for UI in string.xml, string used for like types use enum class or other suitable".

### Hardcoded hex colors — VIOLATIONS

| File:Line | Value | Should be |
|---|---|---|
| `bottom_sheet_paycard_details.xml:93,193` | `#393C40` (card icon bg) | `@color/duitnow_card_icon_overlay` (already exists at `colors.xml:10`) |
| `bottom_sheet_review_cc.xml:99,193` | `#393C40` (card icon bg) | `@color/duitnow_card_icon_overlay` |
| `fragment_transaction_detail.xml` (verify) | check for `#` | — |

### Hardcoded `android:textSize` — VIOLATIONS (should use `@style/`)

| File:Line | Value | Recommended style |
|---|---|---|
| `bottom_sheet_other_amount.xml:43` | `16sp` | `@style/Txt.LabelL.Semibold` |
| `bottom_sheet_paycard_details.xml:310,358,405,452,514,529` | `14sp` | `@style/Txt.LabelM.Medium` |
| `bottom_sheet_paycard_details.xml:325,373,420,466` | `16sp` | `@style/Txt.LabelL.Semibold` |
| `fragment_paycard_review.xml:66` | `32sp` | `@style/TextAppearance.Backbase.H1` |
| `fragment_paycard_review.xml:114,126` | `16sp` | `@style/Txt.LabelL.Semibold` |
| `fragment_paycard_review.xml:137,281` | `14sp` | `@style/Txt.LabelM.Medium` |
| `fragment_paycard_review.xml:310` | `15sp` | `@style/Txt.LabelL.Medium` |
| `fragment_transaction_detail.xml:80` | `32sp` | `@style/TextAppearance.Backbase.H1` |
| `fragment_transaction_detail.xml:107` | `12sp` | `@style/Txt.Caption.Medium` |

### Hardcoded UI strings — VIOLATIONS (should be in `strings.xml`)

**Missing strings that need to be added:**

| String literal | Appears in | Suggested `strings.xml` key |
|---|---|---|
| `"From account"` | `fragment_paycard_review.xml:112`, `fragment_transaction_detail.xml:140` | `cc_payment_from_account_label` |
| `"To account"` | `fragment_paycard_review.xml:149` | `cc_payment_to_account_label` |
| `"Payment option"` | `fragment_paycard_review.xml:188` | `cc_payment_payment_option_label` |
| `"Remarks"` | `fragment_paycard_review.xml:211`, `bottom_sheet_paycard_details.xml:519` | `cc_payment_remarks_label` |
| `"(Optional)"` | `bottom_sheet_paycard_details.xml:534` | `cc_payment_optional_label` |
| `"Referrence Number"` (sic — typo) | `fragment_paycard_review.xml:255` | `cc_payment_reference_number_label` (fix typo) |
| `"Transaction date & time"` | `fragment_paycard_review.xml:279` | `cc_payment_transaction_date_time_label` |
| `"Share Receipt"` | `fragment_paycard_review.xml:308` | **`@string/share_receipt`** (already exists at `strings.xml:4507` — just reference it!) |
| `"Outstanding Balance"` | `fragment_transaction_detail.xml:219` | `cc_payment_outstanding_balance_label` |
| `"Service charge"` | `fragment_transaction_detail.xml:260` | `cc_payment_service_charge_label` |
| `"Total amount"` | `fragment_transaction_detail.xml:281` | `cc_payment_total_amount_label` |
| `"DuitNow Reference No."` | `fragment_transaction_detail.xml:302` | `cc_payment_duitnow_reference_label` |
| `"Reference Number"` | `fragment_transaction_detail.xml:323` | `cc_payment_reference_number_label` |
| `"Other Amount"` | `bottom_sheet_other_amount.xml:41` | **`@string/cc_payment_other_amount`** (already exists at `strings.xml:5227` — just reference it!) |
| `"Physical Card Successfully Requested"` | `bottom_sheet_request_physical_card_success.xml:38` | `cc_request_physical_success_title` |
| `"Your new card is on its way…"` | `bottom_sheet_request_physical_card_success.xml:51` | `cc_request_physical_success_message` |

**Hardcoded data values (not UI strings — but should come from data source, not layout):**

| Value | File:Line | Issue |
|---|---|---|
| `"RM 300.00"`, `"RM 8,000.00"`, `"+RM 300.00"` | `fragment_paycard_review.xml:64`, `bottom_sheet_paycard_details.xml:142`, `fragment_transaction_detail.xml:78` | Hardcoded amounts — should bind from VM/data |
| `"ATLAS Savings Account-i"`, `"ATLAS Credit Card-i"` | multiple | Hardcoded merchant/account names — should bind from data |
| `"**********4994"`, `"**********5772"`, `"•••• •••• •••• 5772"` | multiple | Hardcoded masked account/card numbers — should bind from data |
| `"877920000823972"` | `fragment_paycard_review.xml:266` | Hardcoded reference number — should bind from data |
| `"Friday, June 18, 2024 12:56 PM"` | `fragment_paycard_review.xml:289` | Hardcoded date — should bind from data |
| `"Credit Card Payment"` | `fragment_transaction_detail.xml:105` | Chip text — bind from `Transaction.tag` (already in data model) |
| `"January 20, 2026, 12:48 PM"` | `fragment_transaction_detail.xml:93` | Hardcoded date — bind from `Transaction.date` |

**Note:** Many of these were already flagged as "hardcoded data in layouts" in the compliance review above (Critical #13, Important). The fix is wiring the existing `TransactionListItem.Transaction` fields to the views — which I already did in `BottomSheetTransactionDetailFragment.kt:57-71`. The hardcoded XML strings are now overridden at runtime by `tx.name`, `tx.amount`, `tx.date`, etc. But the **layout defaults remain** — they should be replaced with `tools:text` (design-time only) + empty `android:text` or `@string/placeholder`.

### Enum / type usage — VERIFIED OK

- `PaymentAmountType` at `domain/entity/PaymentAmountOptions.kt:13-18` is already an `enum class` with `STATEMENT_BALANCE`, `OUTSTANDING_BALANCE`, `MINIMUM_PAYMENT`, `OTHER_AMOUNT`. ✅
- `TransactionListItem` at `adapter/TransactionListAdapter.kt:29` is a `sealed class` with `Header` and `Transaction` subclasses — idiomatic Kotlin. ✅
- `TransactionDetailViewModel.State` is `sealed class` (correct per AGENTS.md §10). ✅
- `CreditCardSpendingControlViewModel.UiState`, `CreditCardDetailsViewModel.UiState`, `CreditCardReplacementViewModel.UiState` are `sealed interface` — minor inconsistency vs `sealed class` per AGENTS.md §10 verbatim, but `sealed interface` is Kotlin-idiomatic and the codebase uses both. Low priority to align.

### UI Compliance Summary

| Property | Status |
|---|---|
| Hardcoded hex colors | **2 violations** (`#393C40` × 4 occurrences across 2 files — token exists) |
| Hardcoded `textSize` | **~15 violations** across 4 files (should use `@style/`) |
| Hardcoded UI strings | **~16 missing `strings.xml` entries** + 2 cases where the string already exists but isn't referenced |
| Hardcoded data values in `android:text` | **~12 violations** — should be `tools:text` only + runtime binding |
| Enum / sealed class usage | **PASS** — existing enums + sealed classes are idiomatic |

### Recommended UI fixes (P2 — separate from code review)

1. Replace `#393C40` → `@color/duitnow_card_icon_overlay` in `bottom_sheet_paycard_details.xml:93,193` and `bottom_sheet_review_cc.xml:99,193`.
2. Replace all `android:textSize="Nsp"` with `@style/Txt.*` per the table above.
3. Add ~14 new `<string>` entries to `strings.xml` for the missing UI labels.
4. Reference existing `@string/share_receipt` and `@string/cc_payment_other_amount` where they're currently hardcoded.
5. Convert hardcoded data `android:text="..."` to `tools:text="..."` (design-time only) + remove `android:text` so runtime binding from the ViewModel/Fragment fills the value.
6. Fix typo: `"Referrence Number"` → `"Reference Number"`.