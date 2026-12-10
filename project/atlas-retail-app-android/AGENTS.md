# Project Context: Atlas Retail App (Android) — Bank Muamalat Malaysia Berhad

## Overview
This project is a **Product Led installation** of the **Backbase Retail Banking App** for Android, customized for **Bank Muamalat Malaysia Berhad (BMMB)**. It is a highly modularized application built on the Backbase Mobile SDK, designed to be extended with custom banking features including Islamic financial services (Zakat, Qurban, Sadaqah via Kestrl HUD SDK), DuitNow instant payments, and a full suite of retail banking functionalities.

**Root project name:** `android-banking-apps`  
**Main app module:** `:retail`  
**Namespace:** `com.backbase.modelbank.retailbankingapp`  
**Application ID:** `my.com.muamalat.atlas` (+ flavor suffixes)

## Tech Stack
- **Language**: Kotlin (1.8.22), JVM Target 17
- **UI Framework**: Mixed — XML Views w/ ViewBinding/DataBinding (primary for custom work), Jetpack Compose (some SDK journeys)
- **Architecture**: Modular "Journey" based architecture (MVVM + Koin DI)
- **DI Framework**: Koin 3.4.x (scoped modules per Journey, global singletons in `RetailApplication`)
- **Build System**: Gradle (AGP 8.4.2) with flavor-based configurations
- **Networking**: Backbase SDK Clients (`CallResult` pattern), Moshi for serialization
- **Async**: Kotlin Coroutines (1.7.3) + StateFlow/LiveData
- **Security**: Promon Shield (hook protection, malware scan), FLAG_SECURE on sensitive screens
- **CI/CD**: Fastlane + GitHub Actions, JaCoCo for code coverage, Detekt for static analysis
- **Testing**: JUnit 4 & 5 (JUnit Jupiter), MockK 1.13.x, Truth 1.1.3, Robolectric 4.10.3, Espresso 3.5.x, Coroutines Test

## Project Structure & Key Modules

### Application Module
- **`:retail`** (`my.com.muamalat.atlas`): Main application module.
    - `RetailApplication.kt`: Application class — SDK initialization, Koin module loading, security setup, analytics
    - `RetailActivity.kt`: Single-Activity host — navigation graph, Koin scoped dependencies, router definitions
    - `RetailAppDependencies.kt`: Global Koin module list
    - `RetailAppRouter.kt`: App-level routing (`AppRouting` implementation)
    - `journey/JourneysModule.kt`: Base journey wiring; entitlement-gated post-login setup
    - `journey/`: All feature journeys — dashboard, movemoney, payments, cards, profile, doitnow, etc.
    - `domain/usecase/`: App-level UseCases (Profile, DuitNow, Payments, Cards, Limits)
    - `domain/entity/`: Data models (e.g., `OwnUser`)
    - `domain/mapper/`: Object mappers (e.g., `GetOwnUserToOwnUserMapper`)
    - `custom_authentication/`: Custom eKYC, FMS, and CoolDown challenge resolvers
    - `fms/`: Fraud Management System (Outseer) enrollment
    - `security/`: Promon Shield observer

### Journey Modules (Feature Modules)
- **`:dashboard-journey`**: Dashboard tile system — banner, quick actions, deep routing (JUnit 5 + Detekt) — **reference implementation**
- **`:upcoming-payments-journey`**: Upcoming/scheduled/history payments list and detail (JUnit 4, Robolectric)
- **`:schedule-payments-journey`**: Scheduled payment cancellation and management
- **`:authentication-journey`**: Custom Backbase authentication journey (passcode, biometric)
- **`:user-profile-journey`**: User profile management (address, email, phone, password) — extensive test suite
- **`:notifications-journey`**: Push notification handling and routing (JUnit 5)
- **`:digital-onboarding/*`**: Digital onboarding sub-modules (about-you, product-selector, personal_details, additional_detail, onboarding)
- **`:digital-application/*`**: Digital application sub-modules (application, credit-card)

### Shared Libraries
- **`:app-common`**: Common app-level abstractions — `AppModule.kt`, `UserModule.kt`, `StorageModule.kt`, `IdentityAuthModule.kt`
- **`:custom-client-collection`**: Custom Backbase API clients (UserProfileApi, IslamicApi, LimitsClientApi, DuitNowQRApi, etc.)
- **`:core:ui`**: Shared UI components, design tokens (`themes/DesignTokens.json`), generated colors/dimens/typography — **reuse before adding journey-local UI helpers**
- **`:core:util`**: Shared utilities (`DateTimeFormatUtils`, NetworkManager, DialogUtils, ViewExt, ApiErrorLogger, PDF export, `SimpleDBSClient`, etc.) — **reuse before adding journey-local helpers**
- **`:identity-auth-client-1-authentication-use-case`**: Identity auth use case
- **`:fake-userprofile-use-case`**: Fake user profile use case for testing

### Testing Modules
- **`:uitest-screen-common`**: Page Object Model screens for UI tests
- **`:fake-userprofile-use-case`**: Fake user profile for testing

### Build Infrastructure
- **`build-logic/`**: Custom Gradle plugins (included via `includeBuild`)
- **`gradleScripts/`**: Shared build scripts (`commonDependencies.gradle`, `sonar.gradle`, `encryptor.gradle`)
- **`gradle/backbase.versions.toml`**: Backbase version catalog
- **`fastlane/`**: Fastlane lanes for automated builds and deployments

## Build Variants & Environments
| Flavor        | Purpose                 | App ID Suffix | Notes                              |
|---------------|-------------------------|---------------|-------------------------------------|
| `develop`     | Local dev & debugging   | `.dev`        | Default; mock Google Pay enabled    |
| `sit`         | System Integration Test | `.sit`      | CI pipeline testing                 |
| `uat`         | User Acceptance Test    | `.uat`        | Entrust debug SDK                   |
| `prod`        | Production release      | (none)        | Facebook SDK, Entrust prod, full security |
| `integration` | Integration testing     | `.dev`        |                                     |
| `1rtDev`      | Entrust wallet dev      | `.dev`        | Entrust wallet dev keys             |
| `1rtStg`      | Entrust wallet staging  | `.stg`        | Entrust wallet staging keys         |

## Configuration Files
- **`config.json`**: Per-flavor in `retail/src/<flavor>/assets/backbase/` — API endpoints and server URL
- **`props.yaml`**: Flavor-specific information for Fastlane automation (`fastlane/props.yaml`)
- **`gradle.properties`**: Artifact repository credentials (`backbaseRepoUsername`, `backbaseRepoEncryptedPassword`, `kestrlJitPackAuthToken`, `wiseaiRepoUsername`)
- **`~/.gradle/gradle.properties`**: Developer credentials for Backbase JFrog, JitPack, WiseAI (see `README.md`)
- **`bb-mobile-cli-config.json`**: Backbase Mobile CLI configuration
- **`keystore.properties`**: Signing configuration

## AI Agent Workflow (`.cursor/skills/`)

### Rule precedence

Three tiers of rules apply here. **The most specific tier wins on conflict:**

```
1. This file + .cursor/rules/2*.mdc     Atlas-specific — always wins
2. .cursor/rules/10-android-stack.mdc   Android engineering defaults for the StudioProjects tree
3. ~/.agents/AGENTS.md                  Universal agent rules (safety, scope, output, CodeGraph)
```

Where tier 2 states a modern-Android default that Atlas contradicts — XML over Compose, Koin DI, `LiveData` in existing surfaces, JUnit 4 in most modules — **Atlas wins.** Do not migrate toward tier-2 defaults as drive-by work.

Tier 2 is generated from `~/StudioProjects/ANDROID_RULES.md` by `~/.agents/relink.ps1` and is gitignored; edit the source, not the copy.

### Skills

Use these consistently for faster, more accurate AI-assisted development:

| Skill | When | Command |
|-------|------|---------|
| **remember** | Start/end of session | `/remember restore` / `/remember save` |
| **architect** | Before building a feature | Plan module, Koin scope, nav, API |
| **imprint** | After building UI | Capture patterns → `.cursor/ui-registry.md` |
| **review** | After feature complete | Verify architecture, tests, production readiness |
| **recover** | Build/crash/test failure | Diagnose failure mode before patching |

Global skills (`engineer`, `4-axis-review`, `android-intent-security`, `r8-analyzer`) live in `~/.agents/skills/` and apply here too. `engineer` is the master workflow; this project's `review` skill owns Atlas architecture checks while `4-axis-review` owns performance, security, test gaps, and dead code.

**Context files:**
- `.cursor/memory.md` — session state (created by `/remember save`)
- `.cursor/ui-registry.md` — UI pattern registry (created by `/imprint`)
- `AGENTS.md` — this file (always read first)

`.agents/` is a directory junction to `.cursor/` so both paths resolve to the same files. Only `.cursor/` is tracked by git; session state (`memory.md`, `ui-registry.md`, `reviews/`, `codegraph-status.md`) stays local.

### CodeGraph (local code intelligence) — **mandatory**

Pre-indexed symbol/call graph via MCP — **100% local**, no code sent to external services.

| Item | Detail |
|------|--------|
| Setup | `codegraph init` (once per machine); auto-syncs on file changes |
| Index | `.codegraph/` — **gitignored**; never commit |
| Telemetry | **Disabled** (`codegraph telemetry off`) |
| Session hook | `.cursor/hooks.json` syncs index on workspace open + new chat |
| Session status | `.cursor/codegraph-status.md` (written by the hook on first run; absent until then) |
| Rule | `.cursor/rules/20-codegraph.mdc` (`alwaysApply: true`) |
| Respects | `.gitignore` — credentials in ignored files are not indexed |
| Gaps | Koin runtime DI, Android nav XML, Backbase SDK AARs not in graph |

**Every session — required workflow for agents:**

1. On structural questions → **`codegraph_explore` first** (not a grep/read crawl).
2. Trust returned source unless a staleness banner names a file to `Read` directly.
3. Use Grep/Read only for strings, XML/resources, build files, or SDK gaps above.

CLI fallback: `codegraph explore "<query>"`

## Testing Infrastructure

### Test Libraries Available
| Library                     | Dependency Key              | Use Case                     |
|-----------------------------|-----------------------------|------------------------------|
| JUnit 4                     | `coreDeps.junit`            | Unit test framework          |
| JUnit 5 (Jupiter)           | `deps.jU5api`               | Modern unit test framework   |
| MockK                       | `coreDeps.mockK`            | Kotlin mocking               |
| MockK Android               | `coreDeps.mockKAndroid`     | Android-specific mocking     |
| Truth                       | `coreDeps.truth`            | Fluent assertions            |
| AssertJ                     | `deps.assertJ`              | Alternative assertions       |
| Robolectric                 | `coreDeps.roboElectric`     | Android unit tests on JVM    |
| Coroutines Test             | `coreDeps.coroutinesTest`   | Testing coroutine code       |
| Arch Core Testing           | `coreDeps.archCoreTesting`  | InstantTaskExecutorRule       |
| Espresso                    | `androidDeps.espressoCore`  | Instrumented UI tests        |
| UIAutomator                 | `androidDeps.uiAutomator`   | Cross-app UI tests           |
| Mockito                     | `mockito-kotlin:4.1.0`     | Alternative mocking (app)    |
| MockWebServer               | `coreDeps.mockWebServer`    | API mocking                  |
| Koin Test                   | `coreDeps.koinTest`         | DI graph validation          |

### JUnit Version by Module
| Module | Framework |
|--------|-----------|
| `:dashboard-journey` | JUnit 5 (`useJUnitPlatform()`) |
| `:notifications-journey` | JUnit 5 |
| All other modules | JUnit 4 |

### Test Execution Commands
```bash
# Unit tests for a specific module
./gradlew :upcoming-payments-journey:testDebugUnitTest

# Unit tests for retail module (default develop flavor)
./gradlew :retail:testDevelopDebugUnitTest

# Dashboard journey tests (JUnit 5)
./gradlew :dashboard-journey:testDebugUnitTest

# Custom client API tests
./gradlew :custom-client-collection:testDebugUnitTest

# All unit tests
./gradlew testDebugUnitTest

# Instrumented tests (requires connected device)
./gradlew connectedDevelopDebugAndroidTest -PtestSuite=Smoke
./gradlew connectedDevelopDebugAndroidTest -PtestSuite=Regression

# Build specific flavor
./gradlew :retail:assembleDevelopDebug

# Code coverage report
./gradlew jacocoTestReport
```

### Test Patterns Used in This Project

#### ViewModel Tests (Recommended Pattern)
```kotlin
@ExperimentalCoroutinesApi
class MyViewModelTest {
    private val testDispatcher = StandardTestDispatcher()
    private val mockUseCase: MyUseCase = mockk()
    private lateinit var viewModel: MyViewModel

    @Before
    fun setup() {
        Dispatchers.setMain(testDispatcher)
        viewModel = MyViewModel(mockUseCase)
    }

    @After
    fun tearDown() {
        unmockkAll()
        Dispatchers.resetMain()
    }

    @Test
    fun `given data loaded when success then emit success state`() = runTest {
        coEvery { mockUseCase.getData() } returns Result.Success(data)
        viewModel.loadData()
        val state = viewModel.state.first()
        assertTrue(state is State.Success)
    }
}
```

#### UseCase Tests (Recommended Pattern)
```kotlin
@ExperimentalCoroutinesApi
class MyUseCaseTest {
    private val mockApi: MyApi = mockk()
    private val useCase = MyUseCaseImpl(mockApi)

    @Test
    fun `fetchData when success returns Success result`() = runTest {
        coEvery { mockApi.getData().executeAsSuspended() } returns CallResult.Success(data)
        val result = useCase.fetchData()
        assertTrue(result is FetchResult.Success)
    }

    @Test
    fun `fetchData when error returns ServerError result`() = runTest {
        coEvery { mockApi.getData().executeAsSuspended() } returns mockError(500, "Server Error")
        val result = useCase.fetchData()
        assertTrue(result is FetchResult.ServerError)
    }
}
```

## Development Rules for AI Agents

### 1. The Journey Law
- All feature development **must** happen within a Journey module (`:*-journey` or within `retail/.../journey/<feature>/`).
- Never put business logic directly in `RetailActivity` or `RetailApplication`.
- Custom BMMB features in `:retail` follow `journey/<feature>/` package structure.

### 2. XML First
- All **new** custom UI must be written in XML layouts. Do not create new Jetpack Compose.

### 3. Layer Separation (MVVM)
- **View** (`view/` or `ui/`): Only UI rendering and state observation. No API calls.
- **ViewModel** (`viewmodel/` or `ui/`): State management via `StateFlow` or `LiveData`. Calls UseCases. No direct API access.
- **UseCase** (`usecase/`): All business logic and API calls. Returns sealed class results (`Success`, `ServerError`, `NoInternet`, etc.).
- **Koin Module** (`*Module.kt`): Wires UseCase, ViewModel, and API dependencies. Loaded globally or scoped.
- **Reference:** `dashboard-journey/src/main/java/com/backbase/android/journey/dashboard/`
- **Search-as-you-type:** use the Flow pipeline in `.cursor/rules/24-debounced-search.mdc` (`debounce` → `distinctUntilChanged` → `collectLatest`); never bare `StateFlow.distinctUntilChanged()`.

### 4. Dependency Injection Rules (Koin)
- **Global singletons** (API clients, configs) → loaded in `RetailAppDependencies.kt` via `RetailApplication.setupDependencies()`
- **Journey-scoped dependencies** → use `scope<SomeJourneyScope>` in journey modules
- **Dynamic load/unload** → load on journey entry, unload on destroy (see `DuitNowQRJourney.kt` pattern)
- **Activity-scoped dependencies** → declared in journey or activity scope
- **CRITICAL**: Never load a module globally that another journey also loads/unloads. This causes `NoBeanDefFoundException` when the other journey unloads its scope.

### 5. Error Handling Pattern (CallResult)
All API calls use the Backbase `CallResult` pattern:
```kotlin
when (val result = api.someCall().executeAsSuspended()) {
    is CallResult.Success -> Result.Success(result.data)
    is CallResult.Error -> when (result.errorResponse.responseCode) {
        ErrorCodes.NO_INTERNET.code -> Result.NoInternet
        ErrorCodes.USER_ABORTED_OPERATION.code -> Result.UserAborted
        else -> Result.ServerError(result.errorResponse.responseCode, result.errorResponse.errorMessage)
    }
    is CallResult.None -> Result.ServerError()
}
```

### 6. Testing Mandatory
- Any new feature or bug fix **must** include unit tests.
- **ViewModel tests**: Mock UseCases, verify state transitions via `StateFlow`/`LiveData`
- **UseCase tests**: Mock API clients, verify `CallResult` → sealed class mapping
- **Use existing test libraries**: MockK for mocking, Truth/AssertJ for assertions, `runTest`/`StandardTestDispatcher` for coroutines
- Target test location: `src/test/java/` (unit tests), `src/androidTest/java/` (instrumented tests)
- Reference existing patterns in `dashboard-journey/src/test/`, `upcoming-payments-journey/src/test/`, `user-profile-journey/src/test/`

### 7. Backbase SDK Priority
- Always check if a **Backbase SDK component** exists before writing custom logic.
- Use version catalogs (`libs`, `backbase`, `foundationLibs`, etc.) for dependency versions.
- Custom API clients go in `:custom-client-collection` extending `SimpleDBSClient`.

### 7b. Core shared packages (`:core:ui`, `:core:util`) — no redundant helpers
`:core:ui` and `:core:util` are the **shared home** for reusable UI and utilities across journeys and modules.

**On every feature, bugfix, refactor, or code review:**
1. **Search `:core:util` / `:core:ui` first** before adding local helpers, formatters, extensions, dialogs, buttons, or design tokens.
2. **Reuse** existing APIs (e.g. `formatDateTime` / `DateTimeFormats`, `DialogUtils`, `onClick` / `ViewExt`, `LoadingMaterialButton`, design tokens) — do not re-implement the same logic in `:retail` or a journey.
3. **Extend shared code** when something is almost right — improve `:core:*` (+ tests) and migrate callers, rather than forking a near-duplicate.
4. **Review finding**: local duplicates of `:core:*` APIs are must-fix; prefer migration over leaving parallel copies.
5. **New cross-module helpers** belong in `:core:util` or `:core:ui`, not in a single journey package.

Cursor rule (always applied): `.cursor/rules/22-core-shared-packages.mdc`

### 8. Navigation Pattern
- Use `NavController.navigateSafe()` (from `business-journey-common`) to avoid `IllegalArgumentException` on duplicate navigation.
- App-level nav graphs: `retail/src/main/res/navigation/navigation_retail.xml` and tab graphs.
- Journey nav graphs: per journey module under `src/main/res/navigation/`.
- Deep linking from Dashboard uses `DashboardRouting` interface → `DashboardRouter` in `:retail`.

### 9. Security Considerations
- `FLAG_SECURE` is applied to sensitive screens (e.g., eKYC OCR screens).
- Promon Shield is active — `@HookProtection` on `RetailApplication`.
- Font scaling is disabled for consistent UI (`attachBaseContext` override).
- Outseer FMS SDK collects touch events for fraud management.
- Do not log sensitive data (passwords, tokens, IC numbers) to production logs.
- Never persist credentials in `.cursor/memory.md`.

### 10. Code Style
- Use backtick-style test names: `` `given X when Y then Z` ``
- Use `sealed class` for state and result types (not enums or plain classes)
- Prefer `StateFlow` over `LiveData` for new ViewModels
- Use `coEvery`/`coVerify` (MockK) for suspend function mocking
- Follow existing naming: `*UseCase`, `*UseCaseImpl`, `*ViewModel`, `*Module`, `*Router`, `*Api`
- UI: use design tokens from `:core:ui` (`@color/`, `@dimen/`, `@style/`) — no hardcoded hex values
- Prefer `:core:util` / `:core:ui` shared APIs over journey-local copies (see rule **7b**)

## Common Build Failure Quick Reference

| Failure | Fix |
|---------|-----|
| Backbase artifact resolve fail | Add credentials to `~/.gradle/gradle.properties` |
| `NoBeanDefFoundException` | Fix Koin module scope — do not load globally what journeys unload |
| Facet ID / auth fail | Register debug keystore Facet ID with Backbase Identity |
| Wrong API endpoint | Check `retail/src/<flavor>/assets/backbase/config.json` |
| Instrumented test not found | Pass `-PtestSuite=Smoke` or `-PtestSuite=Regression` |
| Windows `FileSystemException` / `Couldn't delete` `R.jar` / `classes.jar` (file in use) | **Not a code bug.** `./gradlew --stop` → clean locked modules → rebuild with `--no-daemon`. See `/recover` Windows file-lock section. |

Use `/recover` skill for systematic diagnosis.
