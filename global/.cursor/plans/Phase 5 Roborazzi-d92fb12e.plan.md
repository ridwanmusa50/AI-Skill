<!-- d92fb12e-0060-44ea-9969-4d913f3e83df -->
---
todos:
  - id: "deps"
    content: "Add Roborazzi/Robolectric to version catalog + hudhudsdk Gradle"
    status: pending
  - id: "tests"
    content: "Write HistoryCard, ZakatReviewContent, AetherButton screenshot tests"
    status: pending
  - id: "goldens"
    content: "Record and commit golden PNGs; verify testDebugUnitTest"
    status: pending
  - id: "docs"
    content: "Mark Phase 5 done in phase4 plan / design status note"
    status: pending
isProject: false
---
# Phase 5 — Roborazzi screenshot tests (Zakat first)

## Decision

Follow the approved design: **Roborazzi + Robolectric** on AGP **8.4.2** (Google Preview Screenshot Testing needs AGP ≥ 8.5 — out of scope). Phase **6** (review checklist / compose-rules) stays out of this change.

## Approach

Manual `createComposeRule` + `captureRoboImage()` tests that call **public** composables with [`ZakatPreviewData`](hudhudsdk/src/main/java/io/kestrl/hud/sdk/ui/zakat/preview/ZakatPreviewData.kt) / leaf APIs — not private `@HudPreview` functions (file-private, unreachable from `src/test`).

```mermaid
flowchart LR
  fixtures[ZakatPreviewData]
  tests[Roborazzi tests]
  goldens[src/test/snapshots]
  ci[testDebugUnitTest via Fastlane verify]
  fixtures --> tests
  tests --> goldens
  tests --> ci
```

## Targets (3 payment surfaces)

| Test | Composable | Fixture |
|---|---|---|
| History card states | public `HistoryCard` in [`ZakatMainScreen.kt`](hudhudsdk/src/main/java/io/kestrl/hud/sdk/ui/zakat/ZakatMainScreen.kt) | `pendingFitrah` / `completedFitrah` / `failedFitrah` |
| Review | public `ZakatReviewContent` in [`ZakatReviewScreen.kt`](hudhudsdk/src/main/java/io/kestrl/hud/sdk/ui/zakat/ZakatReviewScreen.kt) | `reviewMyself` |
| Design-system leaf | public `AetherButton` in [`AetherButton.kt`](hudhudsdk/src/main/java/io/kestrl/hud/sdk/ui/common/AetherButton.kt) | enabled + disabled |

Each wraps `HudPreviewTheme { … }` for parity with Studio previews.

## Build wiring

1. [`gradle/libs.versions.toml`](gradle/libs.versions.toml) — add Roborazzi + Robolectric versions/libs/plugin (pin a current stable Roborazzi that supports AGP 8.4 / Compose BOM 2024.09).
2. Root [`build.gradle.kts`](build.gradle.kts) — `alias(libs.plugins.roborazzi) apply false`.
3. [`hudhudsdk/build.gradle.kts`](hudhudsdk/build.gradle.kts):
   - apply Roborazzi plugin
   - `testOptions.unitTests.isIncludeAndroidResources = true`
   - `testImplementation` Roborazzi, Roborazzi Compose, Robolectric, Compose UI test JUnit4
4. No Fastlane change required — [`fastlane/Fastfile`](fastlane/Fastfile) already runs `:hudhudsdk:testDebugUnitTest` in `verify`.

## Test layout

- Package: `hudhudsdk/src/test/java/io/kestrl/hud/sdk/ui/zakat/`
- Files: `ZakatHistoryCardScreenshotTest.kt`, `ZakatReviewScreenshotTest.kt`, `AetherButtonScreenshotTest.kt`
- Pattern: `@RunWith(RobolectricTestRunner::class)`, `@GraphicsMode(NATIVE)`, `@Config(sdk = [31])`, `createAndroidComposeRule` / `createComposeRule`, then `onRoot().captureRoboImage("name.png")`
- Commit generated goldens under Roborazzi’s default output path (typically `hudhudsdk/src/test/snapshots/…`) after a local record run

## Verification

1. Record: `./gradlew :hudhudsdk:recordRoborazziDebug` (or project’s Roborazzi record task)
2. Verify: `./gradlew :hudhudsdk:testDebugUnitTest`
3. Confirm Fastlane verify still green locally for the SDK test task

## Out of scope

- Phase 6 guardrails / `compose-rules`
- Expanding beyond Zakat + AetherButton
- AGP upgrade / Google Compose Preview Screenshot Testing
- Preview-scanner auto-capture of all `@HudPreview` sites
- Changing production UI
