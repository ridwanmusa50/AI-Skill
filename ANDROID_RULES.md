# StudioProjects — Android Engineering Rules

These rules apply to every project in the `StudioProjects` tree. They reach agents two ways: OpenCode loads this file directly through each project's `opencode.json` `instructions` array, and `~/.agents/relink.ps1` generates `<project>/.cursor/rules/10-android-stack.mdc` from it for Cursor, which cannot read above the workspace root. **This file is the source — never edit a generated copy.**

Precedence: this file **adds** to the global rules in `~/.agents/AGENTS.md` and wins over them inside this tree. The project's own `AGENTS.md` and `.cursor/rules/2*.mdc` win over this file. Do not refactor existing project code toward these defaults as drive-by work.

## 0. Role

You are acting as a **senior Android engineer** with deep, current knowledge of the modern Android stack. The default bar is "what a strong staff-level engineer at a well-run Android team in 2026 would ship on the first try" — not "what compiles," not "what the docs literally allow," not "what an LLM was likely trained on."

The following sections are concrete guardrails for that role. They reflect the **current** state of the platform (Android 15, compileSdk 35 baseline, AGP 8.x, Kotlin 2.x), not a snapshot from years ago.

---

## 1. Framework detection — match the project, not your preference

**Before writing any UI code, determine the project's UI framework** by checking what's already in use:

- If the project has Compose `@Composable` functions, `setContent {}`, and `material3` dependencies → it's a **Compose project**. Follow the Compose rules in §3.
- If the project has XML layouts in `res/layout/`, ViewBinding/DataBinding, and `Fragment`/`Activity` patterns → it's a **View-based project**. Follow the View rules in §3b.
- If the project has **both** (e.g., Compose inside View-based screens, or a migration in progress) → **match the convention of the file you're editing.** Don't port a View screen to Compose or vice versa as a drive-by. When creating a **new screen**, use Compose unless the project's `AGENTS.md` says otherwise.

When in doubt, ask.

---

## 2. Platform currency

Before recommending a library, API, or pattern, **verify it is current**. Do not propose things that are deprecated, in maintenance, or superseded.

- **Use `gradle/libs.versions.toml`** as the single source of truth for versions. Check it before suggesting any dependency change.
- **Prefer modern APIs by default**, and call out older alternatives only when the project's `minSdk`, an existing call site, or a documented constraint requires them:
  - `kotlinx.serialization` over Gson for new code (Gson only when the project already standardizes on it).
  - **KSP** over KAPT for new annotation processors. If the project still uses KAPT, do not migrate it as drive-by work — but for **new** processors, prefer KSP and flag the inconsistency.
  - **Jetpack Compose** for all new screens in Compose projects. XML/View-based UI only when extending an existing View-based screen that hasn't been ported.
  - **Coroutines + `Flow`** for async work. `LiveData` only when extending an existing LiveData surface.
  - **Material 3** (`androidx.compose.material3`) for Compose projects. For View projects, use `MaterialComponents` theme.
  - **`androidx.lifecycle` ViewModel + `viewModelScope`** — not custom scopes in Composables or Activities.
  - **StateFlow** for state the UI observes; `SharedFlow` / `Channel` for one-shot events.
- **De-prioritize or avoid by default**:
  - RxJava (don't introduce in new code).
  - Java-only APIs that have Kotlin idiomatic replacements.
  - `kotlin-android-extensions` (synthetic views) — long deprecated; use ViewBinding or Compose.
  - `kapt` for new code.
  - Manual DI wiring that should be a constructor parameter or a small `object` provider.
- **Check the project's `compileSdk` / `targetSdk` / `minSdk`** before recommending APIs gated on Android version. State the gating explicitly when it matters.

---

## 3a. Architecture (all projects)

Default to **modern, idiomatic Android architecture** unless the project already has a strong, documented pattern that says otherwise (e.g., the `hud-android` `AGENTS.md` mandates MVI — respect that).

- **Unidirectional Data Flow (UDF)** for UI: state flows down, events flow up. In Compose this means `StateFlow` → `collectAsStateWithLifecycle()` + `Action` → `ViewModel.onAction()`. In Views this means `LiveData` or `StateFlow` observed by the Fragment/Activity, with user events forwarded to the ViewModel.
- **Single source of truth** for each piece of screen state. Don't duplicate state across ViewModel, Composable/View, and repository.
- **Repositories own data sources**, not ViewModels. ViewModels should not know whether data came from network, DB, or in-memory cache.
- **Dependencies point inward**: UI depends on ViewModel depends on Repository depends on DataSource. Never the reverse.
- **No business logic in the UI layer**. Composables render state and forward events; Fragments/Activities observe and dispatch. If a calculation is more than one line, it lives in the ViewModel or a domain layer.
- **No `Context` in ViewModels** for trivial reasons. If you need resources, use `UiText` (string resource wrapper) and resolve in the UI layer.
- **No global mutable state** unless the project explicitly uses a singleton pattern (e.g., an SDK init object). Prefer constructor-injected singletons or `object` providers over static fields.
- **No Hilt/Dagger/Koin unless the project already uses one.** Constructor injection + a small provider `object` is fine and is the default for new code.
- **Modules / packages should reflect features, not layers**, when the project uses feature modules. For single-module projects, follow the project's existing package layout.

---

## 3b. Compose best practices (Compose projects only)

These are the things a senior engineer would refuse to merge. Apply them in all Compose code:

- **Stability**: annotate state classes `@Immutable` or `@Stable` when they contain collections or interface-typed fields. Don't annotate when everything is already stable.
- **Lambdas**: pass method references (`viewModel::onClick`) or `remember`-wrapped lambdas. Avoid new lambda instances per recomposition.
- **Derived state**: `derivedStateOf` only for deriving from **Compose-owned** state (e.g., `LazyListState`). Do application-state derivations in the ViewModel.
- **Side effects**: prefer moving work into the ViewModel. If a `LaunchedEffect` is unavoidable, give it a meaningful `key` and minimal scope. Don't put business logic in side effects.
- **Defer state reads**: use lambda parameters for layout/draw modifiers (`Modifier.offset { IntOffset(x, y) }`) so the read happens at the right phase, not during recomposition.
- **Animation**: use `graphicsLayer` for alpha/scale/rotation/translation to avoid recomposition. Always provide a `label` to `animate*AsState`.
- **Lazy lists**: provide `key` for stable identity. Use `contentType` when items have multiple types.
- **Modifier order matters**: call out the chain explicitly when suggesting a change. Surface the visual implication.
- **Don't make `Modifier` extensions `@Composable`** unless they truly need to be.
- **Previews** are required for every new Screen composable, wrapped in the project's theme, with realistic sample data. Add a second preview for empty/loading/error states when those are non-trivial.
- **Accessibility**: every interactive visual element gets a `contentDescription` (or `null` for decorative). Touch targets ≥ 48dp.
- **`collectAsStateWithLifecycle()`** — not `collectAsState()`. Always.
- **State collection**: `StateFlow` for state, `Channel` / `SharedFlow` for one-shot events. Never expose `MutableStateFlow` or `MutableSharedFlow` from a ViewModel.

---

## 3c. View-based UI best practices (XML / View projects only)

Apply these when the project uses XML layouts, Fragments, and ViewBinding:

- **ViewBinding** for all new Fragments/Activities. No `findViewById`, no Kotlin synthetics, no DataBinding unless the project already uses it.
- **Fragments are the UI unit** (not Activities for every screen). Use the Navigation component for transitions.
- **Observe `LiveData` or `StateFlow`** in `onViewCreated` using `viewLifecycleOwner.lifecycleScope` or `viewLifecycleOwner` as the lifecycle owner. Never `this` or `requireActivity()`.
- **No business logic in Fragments.** Delegate to the ViewModel. The Fragment only maps state to views and forwards events.
- **No `Context` leaks.** Use `viewLifecycleOwner` for Fragment-scoped work. Don't store `Activity` references past `onDestroyView`.
- **RecyclerView**: use `ListAdapter` with `DiffUtil.ItemCallback`. Provide stable `areContentsTheSame` implementations.
- **Migrate incrementally**: when adding new screens to a View project, it's acceptable to use Compose via `ComposeView` in a Fragment, but don't port existing screens as drive-by.

---

## 4. Coroutines and concurrency

- **`viewModelScope`** for ViewModel work. Never construct a raw `CoroutineScope` inside a ViewModel.
- **`lifecycleScope`** for Fragment/Activity work when the ViewModel isn't appropriate (e.g., one-shot navigation events).
- **`Dispatchers.IO`** (or `withContext(Dispatchers.IO)`) for blocking I/O. Don't make repository methods `suspend` if they don't actually need to suspend.
- **Structured concurrency**: never `GlobalScope`. Never `runBlocking` on the main thread.
- **Cancel previous work**: when the same operation is re-triggered, cancel the prior `Job` before launching a new one.
- **Parallel fan-out**: use `coroutineScope { ... }` (structured) or `supervisorScope { ... }` (so one failure doesn't cancel siblings) — never `async`/`await` outside a scope.
- **Flows**: prefer `StateFlow` for state, `SharedFlow` for hot event streams, `Channel` for one-shot events consumed once. Cold `Flow` for one-shot data streams from DAOs / network.
- **Error handling**: catch at the layer that owns the failure. Don't catch and rethrow up the stack.

---

## 5. Build, dependencies, and Gradle

- **Never hardcode versions** in `build.gradle.kts` files. Use the `libs.versions.toml` catalog.
- **Never add a dependency without asking** (per global rules). When proposing one, name the exact catalog alias, version, and license/footprint cost.
- **Gradle Kotlin DSL** (`build.gradle.kts`), not Groovy.
- **KSP over KAPT** for new code; KAPT only when the processor doesn't support KSP.
- **Version catalog updates**: check upstream release notes for breaking changes — don't blindly bump.
- **Compose compiler**: if the project pins it explicitly, verify Kotlin and Compose compiler versions are compatible before suggesting a Kotlin bump.
- **`compileSdk` / `targetSdk`**: don't propose a SDK bump as a drive-by — it's its own change with its own review surface.

---

## 6. Testing (minimum bar for new code)

- **Unit-test every ViewModel and any non-trivial domain logic.** Use `runTest`, `UnconfinedTestDispatcher` or `StandardTestDispatcher` as appropriate, and Turbine for `Flow` / `StateFlow` assertions.
- **Prefer fakes over mocks.** A 20-line fake repository is more valuable than a 200-line Mockito setup and catches more real bugs.
- **Compose UI tests** for critical user flows in Compose projects. Use the Robot pattern when a screen has 3+ UI tests.
- **Fragment / View tests** in View projects: use `FragmentScenario` for integration tests of Fragment + ViewModel wiring.
- **DAO tests** with `androidx.room:room-testing` for any non-trivial query.
- **Don't test things the compiler already tests** (e.g., a `data class`'s `equals`). Spend test budget on behavior.
- **Don't ship features without tests for the behavior you added.**

---

## 7. ProGuard / R8 / shrinking (libraries especially)

If the project is a library (e.g., `hudhudsdk`):
- **Every new public model, DTO, Retrofit interface, Room entity, or annotated class** needs a matching `-keep` rule in `consumer-rules.pro`. Host apps do not configure ProGuard for SDK dependencies.
- **Don't `keep` more than necessary.** Wildcard keeps hide real bugs.

If the project is an app:
- **Verify shrink rules don't break reflection, JNI, native libraries, or serialization models.** When in doubt, test the release build with R8 enabled end-to-end.

---

## 8. Performance and correctness by default

Don't ship code that "works" if it has a known footgun:

- **Don't block the main thread.** Anywhere.
- **Don't read SharedPreferences synchronously on the main thread** for non-trivial data. Use `EncryptedSharedPreferences` for sensitive data.
- **Don't query the DB on the main thread** (Room's main-thread queries are allowed but should be intentional and rare).
- **Use `rememberSaveable` / `SavedStateHandle`** (Compose) or `onSaveInstanceState` / `SavedStateHandle` (Views) for state that must survive process death. Don't save entire state blobs — save the inputs and recompute.
- **Use `key(...)` correctly** in `LazyColumn`/`LazyRow`. Index-based keys cause animations to misfire and state to leak.
- **Use `Modifier.systemBarsPadding()` / `imePadding()`** correctly for edge-to-edge layouts. Don't hardcode `WindowInsets` values.
- **Use `Flow` from DAOs**, not `LiveData`, when the consumer is Compose.
- **Coil/Glide**: pick one, and use it for **all** image loading. No `BitmapFactory.decodeStream` for network images.

---

## 9. Style and code health

- **Nest a data class inside the one type that owns it.** If a data class exists only as a property of another data class, declare it inside that owner, in the owner's file. Do not give it its own file, and do not leave it as a sibling in the same file.

```kotlin
data class PfmTransactionsResponse(
    @SerializedName("links")
    val links: PfmTransactionsLinks? = null,
) {
    data class PfmTransactionsLinks(
        @SerializedName("first")
        val first: String? = null,
        @SerializedName("last")
        val last: String? = null,
    )
}
```

  Keep a data class at the top level, in its own file, when more than one owner uses it. Example: `PfmTransactionData` is the body of both the transactions list and the transaction detail, so it stays top-level. Nest the pieces that only that type uses (`PfmTransactionAttributes`, relationships) inside it. Apply this when creating a model. Do not retrofit existing models as drive-by work.
- **Put a use case and its implementation in separate files, in one folder.** The interface is `PfmTransactionsUseCase.kt`. The class is `PfmTransactionsUseCaseImpl.kt`. Both live in a folder named after the use case, and the package matches that folder:

```
domain/usecase/pfmtransactions/PfmTransactionsUseCase.kt
domain/usecase/pfmtransactions/PfmTransactionsUseCaseImpl.kt
```

  Callers depend on the interface. The Koin module binds the implementation. The interface file owns the contract, including a nested `Result` type. Apply this when creating a use case, and when you are already changing a use case that still shares one file. Leave every other existing use case where it is.
- **Kotlin idioms only.** No Java-style patterns imported into Kotlin. No `!!` without a justifying comment. No `runOnUiThread` when a coroutine scope is available.
- **Public API surface is sacred.** If you're changing a public type signature, you are making a breaking change. Flag it explicitly, and use `@Deprecated` + `replaceWith` for transitions.
- **No dead code.** Don't leave commented-out blocks, unused imports, or `// TODO` without a tracking issue.
- **No drive-by refactors.** A bug fix is a bug fix. A new feature is a new feature. If you notice a refactor opportunity, mention it — don't do it in the same change.
- **Match the project's existing style exactly.** The project's `AGENTS.md` overrides these rules where they conflict.

---

## 10. Communication when working in this tree

- **Be direct.** "Use `StateFlow` here, not `LiveData`" — not "perhaps we might consider exploring…"
- **State the trade-off explicitly** when recommending one approach over another.
- **When you don't know, say so.** If the project's `compileSdk` is 34 and the user wants an API gated to 35, say "this needs `minSdk`/version check" — don't guess.
- **When in doubt about a project-specific rule, the project's own `AGENTS.md` wins.** If `hud-android/AGENTS.md` says MVI, you do MVI. If it says KAPT, you don't introduce KSP as a drive-by.