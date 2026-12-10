---
name: Intrabank form restore fix
overview: Fix IntraBank form↔review back-navigation so recipient reference and schedule (Later/Recurring date) restore from a single paymentData source, and Continue always sends that populated data to review.
todos:
  - id: form-ssot
    content: Seed currentPaymentData from Form ViewModel on back; navigate review with viewModel.paymentData; keep currentPaymentData in sync
    status: completed
  - id: schedule-restore
    content: ScheduleView.setup syncs paymentData and restores Later/Recurring date UI from paymentSchedule
    status: completed
  - id: desc-validate
    content: PaymentDescriptionInputView.validate always writes EditText into memo/additions
    status: completed
  - id: tests
    content: Unit tests for description validate sync; schedule restore if covered
    status: completed
isProject: false
---

# Fix IntraBank form restore after Review back

## Root cause

```mermaid
sequenceDiagram
    participant Form as FormScreen
    participant Args as JourneyArgs
    participant FormVM as FormViewModel
    participant SchedVM as ScheduleViewModel
    participant Review as ReviewScreen

    Form->>Args: onViewCreated reads args
    Note over Form: currentPaymentData = args.toPaymentData() stale A2
    Form->>SchedVM: setup; tab from selectedTabSection Later
    SchedVM-->>Form: may publish old B with memo+Later
    Form->>FormVM: later overwritten by A2 from other fields
    Note over SchedVM: onDataChanged(A2) replaces Later with Immediate
    Note over Form: Later tab still selected; date label empty; EditText may show old memo
    Form->>Review: fmsRedirect uses currentPaymentData A2
    Note over Review: additions.paymentDescription missing
```

Two diverging copies:

1. [`IntraBankPaymentsFormScreen.kt`](retail/src/main/java/com/backbase/modelbank/retailbankingapp/journey/payments/intrabank/form/IntraBankPaymentsFormScreen.kt) always resets `currentPaymentData` from **nav args** (never updated on Continue), while field updates and validation use **`viewModel.paymentData`**.
2. Review navigation uses the stale copy:
   ```kotlin
   this.paymentData = currentPaymentData!!.toProductPaymentData()
   ```
   Review reads `paymentData.additions["paymentDescription"]` ([`IntraBankPaymentsReviewScreen.kt:107`](retail/src/main/java/com/backbase/modelbank/retailbankingapp/journey/payments/intrabank/review/IntraBankPaymentsReviewScreen.kt)).
3. [`ScheduleViewModel.onDataChanged`](retail/src/main/java/com/backbase/modelbank/retailbankingapp/journey/payments/schedule/ScheduleViewModel.kt) replaces schedule state with that stale Immediate object while `selectedTabSection` stays Later → Later tab selected, date not filled (`laterTabSelected()` returns null).
4. Defense gap: [`PaymentDescriptionInputView.validate`](retail/src/main/java/com/backbase/modelbank/retailbankingapp/journey/payments/PaymentDescriptionInputView.kt) can return true when the EditText has text **without** writing it into `paymentData.memo` / `additions`.

## Fix (single source of truth)

### 1. Form screen — seed and navigate from Form ViewModel

In [`IntraBankPaymentsFormScreen.kt`](retail/src/main/java/com/backbase/modelbank/retailbankingapp/journey/payments/intrabank/form/IntraBankPaymentsFormScreen.kt):

- On `onViewCreated`, if `viewModel.paymentData` already has user progress (e.g. non-null `fromParty` / `amount` / non-Immediate schedule / non-blank memo), set `currentPaymentData = viewModel.paymentData`; otherwise hydrate from args and assign into `viewModel.paymentData` so both share the **same instance**.
- In `fmsRedirectToReviewScreen`, pass `viewModel.paymentData.toProductPaymentData()` (not `currentPaymentData`).
- Keep `currentPaymentData` in sync whenever the form observer updates: `currentPaymentData = upDatedPaymentData` alongside `viewModel.paymentData = upDatedPaymentData`.

### 2. ScheduleView — sync form paymentData on setup

In [`ScheduleView.setup`](retail/src/main/java/com/backbase/modelbank/retailbankingapp/journey/payments/schedule/ScheduleView.kt):

- At the start of `setup`, call `viewModel.onDataChanged(paymentData)` so Schedule VM uses the form’s restored instance (Later/Recurring + date intact).
- Drive tab UI from schedule data: prefer `getCurrentTabIndex()` (based on `paymentSchedule`) over `getCurrentSelectedSectionTabIndex()` alone when restoring, so Later/Recurring dates call `updateLaterTabValues` / `updateRecurringTabValues`.

### 3. Description field — sync on validate

In [`PaymentDescriptionInputView.validate`](retail/src/main/java/com/backbase/modelbank/retailbankingapp/journey/payments/PaymentDescriptionInputView.kt):

- Always `onUpdatePaymentData(paymentData, submitValue)` before returning success so Continue cannot leave EditText out of sync with `additions[KEY_PAYMENT_DESCRIPTION]`.

### 4. Tests

- Extend description unit tests: typed text present → validate writes memo + `paymentDescription`.
- Add/adjust ScheduleViewModel or form-level test if one exists for restore: Later schedule on `onDataChanged` keeps date when re-setup with same paymentData.

## Out of scope

- DuitNow description/recipient fields
- FMS analyse payload changes beyond using the same `viewModel.paymentData` already passed today
- Credit-card pay form (same description view benefits from validate sync only)

## Acceptance

1. Fill form + recipient ref → Continue → review shows remarks.
2. Back → change When to Later/Recurring, set date, recipient ref → Continue → review shows remarks + schedule.
3. Back again → form shows same When, **date**, and recipient ref.
4. Continue without retyping → review still shows recipient reference.