---
name: PFM UseCaseResult unify
overview: Replace per-UseCase sealed Result types in the three PFM UseCases with the shared retail `UseCaseResult`, add a small PfmApiResult mapper + error-code constants for PFM-specific failures, and update callers/tests.
todos:
  - id: pfm-mapper
    content: Add PfmErrorCodes + PfmApiResult.toUseCaseResult()
    status: completed
  - id: pfm-usecases
    content: Migrate Token / SpendingInsight / UnmaskedAccount to UseCaseResult
    status: completed
  - id: pfm-callers
    content: Update ViewModels + Tile to UseCaseResult / PfmErrorCodes
    status: completed
  - id: pfm-tests
    content: Update unit tests and run targeted Gradle test command
    status: in_progress
isProject: false
---

# Unify PFM UseCases on shared `UseCaseResult`

## Recommendation (locked)

Reuse [`UseCaseResult`](retail/src/main/java/com/backbase/modelbank/retailbankingapp/utils/ext/UseCaseResultExt.kt) — the project’s shared API result for UseCases (Success / Error / ServerError / NoInternet / Unauthorized). Delete the nested `Result` sealed types on the three requested UseCases.

```mermaid
flowchart LR
  Repo[PfmApiResult] --> Mapper[toUseCaseResult]
  Mapper --> UC[UseCaseResult]
  UC --> VM[ViewModels]
```

### Domain-specific cases (Token)

`MissingUserProfile` / `MissingConfiguration` do not exist on `UseCaseResult`. Map them to:

- `UseCaseResult.Error(errorCode = PfmErrorCodes.MISSING_USER_PROFILE)`
- `UseCaseResult.Error(errorCode = PfmErrorCodes.MISSING_CONFIGURATION)`

Add a small constants file, e.g. [`PfmErrorCodes.kt`](retail/src/main/java/com/backbase/modelbank/retailbankingapp/domain/usecase/PfmErrorCodes.kt):

```kotlin
object PfmErrorCodes {
    const val MISSING_USER_PROFILE = 1
    const val MISSING_CONFIGURATION = 2
}
```

Align dashboard profile-missing check with `MISSING_USER_PROFILE` (replace `PfmDashboardViewModel.PROFILE_UNAVAILABLE`).

### Shared `PfmApiResult` mapper

Add [`PfmApiResultExt.kt`](retail/src/main/java/com/backbase/modelbank/retailbankingapp/domain/usecase/PfmApiResultExt.kt) next to the UseCases:

| `PfmApiResult` | `UseCaseResult` |
|---|---|
| `Success(data)` | `Success(data)` |
| `ConfigurationError` | `Error(MISSING_CONFIGURATION)` |
| `HttpError` (code >= 500) | `ServerError(code, message)` |
| `HttpError` (else) | `Error(code, message)` |
| `NetworkError` (`IOException`) | `NoInternet` |
| `NetworkError` (else) | `ServerError(message = cause.message)` |

Use this in Token (create/revoke) and SpendingInsight (all four repo calls). SpendingInsight can then drop duplicated `when` / `mapNetworkError`.

## Files to change

**UseCases (requested)**

1. [`PfmUnmaskedAccountNumberUseCase.kt`](retail/src/main/java/com/backbase/modelbank/retailbankingapp/domain/usecase/PfmUnmaskedAccountNumberUseCase.kt) — `resolve(): UseCaseResult<String>`; drop nested `Result`
2. [`PfmSpendingInsightUseCase.kt`](retail/src/main/java/com/backbase/modelbank/retailbankingapp/domain/usecase/PfmSpendingInsightUseCase.kt) — methods return `UseCaseResult<...>`; `withSession` maps Token `UseCaseResult`; drop nested `Result` + local `mapNetworkError`
3. [`PfmTokenUseCase.kt`](retail/src/main/java/com/backbase/modelbank/retailbankingapp/domain/usecase/PfmTokenUseCase.kt) — `ensureSessionToken()` / `revokeSessionToken(): UseCaseResult<Unit>`; map Credentials nested Result → `UseCaseResult`; drop nested `Result`

**New**

4. `PfmErrorCodes.kt`, `PfmApiResultExt.kt`

**Callers (compile-required)**

5. [`PfmDashboardViewModel.kt`](retail/src/main/java/com/backbase/modelbank/retailbankingapp/journey/dashboard/pfm/PfmDashboardViewModel.kt) — Token/Insight/Unmasked `when` on `UseCaseResult`; treat `Success` + `Error(MISSING_CONFIGURATION)` as “proceed” (same as today); `Error(MISSING_USER_PROFILE)` → profile UI
6. [`PfmDashboardTile.kt`](retail/src/main/java/com/backbase/modelbank/retailbankingapp/journey/dashboard/pfm/PfmDashboardTile.kt) — check `PfmErrorCodes.MISSING_USER_PROFILE`
7. [`PfmSpendingInsightViewModel.kt`](retail/src/main/java/com/backbase/modelbank/retailbankingapp/journey/pfm/insight/PfmSpendingInsightViewModel.kt)
8. [`LatestTransactionsViewModel.kt`](retail/src/main/java/com/backbase/modelbank/retailbankingapp/journey/dashboard/transaction/card/LatestTransactionsViewModel.kt)
9. [`PfmTransactionsListViewModel.kt`](retail/src/main/java/com/backbase/modelbank/retailbankingapp/journey/pfm/transactions/PfmTransactionsListViewModel.kt) — only if it references Unmasked/Token Result (verify; update if needed)

**Tests**

10. `PfmTokenUseCaseTest`, `PfmSpendingInsightUseCaseTest`, `PfmDashboardViewModelTest`, `PfmSpendingInsightViewModelTest`, `LatestTransactionsViewModelTest` — assert `UseCaseResult.*`

## Out of scope

- [`PfmCredentialsUseCase`](retail/src/main/java/com/backbase/modelbank/retailbankingapp/domain/usecase/PfmCredentialsUseCase.kt) nested `Result` (map at Token boundary only)
- [`PfmTransactionsUseCase`](retail/src/main/java/com/backbase/modelbank/retailbankingapp/domain/usecase/PfmTransactionsUseCase.kt) nested `Result` (same pattern; follow-up)
- Moving `UseCaseResult` into `:core:util`

## Verify

```bash
./gradlew :retail:testDevelopDebugUnitTest --tests "*PfmTokenUseCaseTest" --tests "*PfmSpendingInsightUseCaseTest" --tests "*PfmDashboardViewModelTest" --tests "*PfmSpendingInsightViewModelTest" --tests "*LatestTransactionsViewModelTest" --no-daemon
```
