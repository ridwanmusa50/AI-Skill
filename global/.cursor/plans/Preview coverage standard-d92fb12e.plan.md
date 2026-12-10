<!-- d92fb12e-0060-44ea-9969-4d913f3e83df -->
---
todos:
  - id: "std-doc"
    content: "Write coverage standard into AGENTS.md + design spec; create 2026-11-24 coverage plan checklist"
    status: pending
  - id: "cleanup"
    content: "Delete Activity GreetingPreviews; replace empty Summary/PrayerTimeCard previews"
    status: pending
  - id: "payments"
    content: "Zakat/Sadaqah/Aqiqah: consolidate providers, add long/loading scenarios, extract Content for ReviewDonate/EDermaSearch + preview EdermaCategoryList"
    status: pending
  - id: "prayer-home"
    content: "Prayer time + Home: extract XContent, PrayerTimePreviewData, providers, devices preview on main screen"
    status: pending
  - id: "quran"
    content: "Quran: consolidate sibling previews into providers; add missing loading/empty"
    status: pending
  - id: "others"
    content: "Doa, Calendar, Dhikr, Masjid, Qiblat calibration, Settings: extract XContent + PreviewData + providers"
    status: pending
  - id: "common-theme"
    content: "common + theme leaves: one provider per leaf covering variants"
    status: pending
  - id: "verify"
    content: "Compile sdk+app per step; grep checks; spot-render main previews"
    status: pending
isProject: false
---
# Preview coverage standard — plan

Builds on the kit already in place ([`ui/preview/HudPreviewAnnotations.kt`](hudhudsdk/src/main/java/io/kestrl/hud/sdk/ui/preview/HudPreviewAnnotations.kt), `HudPreviewTheme`, `<Feature>PreviewData`) and [`AGENTS.md`](AGENTS.md) §Previews. Phase 4 standardized *how* previews are written. This plan defines *what* to preview, then fills the gaps.

## 1. The standard (written into AGENTS.md + design spec)

### 1.1 Which UI gets a preview (three tiers)

```mermaid
flowchart TD
  root["Root / Activity / ViewModel holder"] -->|"never preview"| screen
  screen["Tier 1: Screen content (XContent or XScreen state+callbacks)"] --> section
  section["Tier 2: Section component (card, sheet, dialog, list item)"] --> leaf
  leaf["Tier 3: Leaf / design system (button, field, chip, skeleton)"]
```

- **Tier 1, screen content:** always preview. It's the stateless `XContent(...)` / `XScreen(state, onAction)`, never the composable that calls `viewModel()`.
- **Tier 2, section component:** preview only if it has at least 2 visual states, is reused in more than one place, or is a sheet/dialog (these can't be seen in the parent preview).
- **Tier 3, leaf / design system:** preview every public leaf in `ui/common` and `theme/Component.kt`, covering all of its visual variants.
- **Never preview:** Activities, `*Root`, anything that needs a ViewModel, Maps/camera/sensor surfaces (preview the overlay around them instead), or private one-off layout helpers.

**Split rule:** extract a composable only to reach Tier 1, or when it meets the Tier 2 criteria. Don't split single-state, single-use blocks just to get a preview.

### 1.2 Scenario matrix (what states to show)

Each preview covers only the states that **change layout** for that composable:

- **Content / Populated:** typical data. Always required.
- **Loading:** skeleton or spinner, if the UI branches on `ApiResponse.Loading` or `isLoading`.
- **Empty:** empty list or null data (the `EmptyContent` / `NoResultsFound` branch).
- **Error:** inline error banner or retry state, only if the composable renders one itself (dialogs from `ErrorHandler` are previewed once, in common).
- **Long content / overflow:** long names, many items, 2-line titles. Required for text-heavy cards and lists, together with `@HudPreviewFontScale`.
- **Status variants:** pending / completed / failed / in progress for payment and history items.
- **Interaction variants:** enabled/disabled, selected/unselected, checked/unchecked, expanded/collapsed for leaves.

### 1.3 Annotation rules per tier

- Tier 1: `@HudPreview` + provider. Add `@HudPreviewDevices` only on the main screen of each feature.
- Tier 2: `@HudPreview` + provider. Add `@HudPreviewFontScale` if text-heavy.
- Tier 3: `@HudPreview` + provider for variants. Add `@HudPreviewFontScale` on text leaves.
- Two or more states means **one function + `PreviewParameterProvider`** (KDoc lists the order). No copy-pasted sibling previews.

### 1.4 Fixture rules

- Fixtures live in `ui/<feature>/preview/<Feature>PreviewData.kt` and providers in `<Screen>StatePreviewProvider.kt`, both `internal`.
- Each feature has at least these canonical samples: `typical`, `empty`, `loading`, `long` (long text, many items), plus status samples where relevant.
- Use literal strings in leaf previews when `stringResource` breaks Layoutlib (the existing AetherButton precedent).

## 2. Gap audit (current state)

**A. No preview at all, and the composable takes a ViewModel.** Fix by extracting a stateless `XContent` (a minimal split; full MVI migration stays out of scope):
- Doa: [`DoaScreen.kt`](hudhudsdk/src/main/java/io/kestrl/hud/sdk/ui/doa/DoaScreen.kt), `DoaListScreen.kt`, `DoaSearchScreen.kt`, `DoaDetailScreen.kt`
- Islamic calendar: `IslamicCalendarScreen.kt`, `IslamicEventsListScreen.kt`, `IslamicCalendarSettingScreen.kt`
- Prayer time screens: `PrayerTimeScreen.kt`, `PrayerTimeSettingScreens.kt`, `PrayerTimeNotificationListScreen.kt`, `PrayerTimeNotificationAudioScreen.kt`, `PrayerTimeLocationByStateScreen.kt`, `PrayerTimeLocationSearch.kt`, `PrayerTimeCalculationMethodScreen.kt`, `PrayerTimeSchoolSetting.kt`, `PrayerTimeHighLatitudeSetting.kt`, `ReminderBeforeAzanScreen.kt`, `ReminderListBeforeAzanScreen.kt`
- Others: `DhikrScreen.kt` (`DhikrCounterScreen`), `MasjidBookmarkScreen.kt`, `homescreen/SettingScreen.kt`, `homescreen/SummaryActivitiesScreen.kt` (`DailyActivitiesScreen`), `qiblat/CompassCalibrationScreen.kt`
- Sadaqah: `ReviewDonateScreen.kt`, `EDermaSearchScreen.kt`, `EdermaCategoryListScreen.kt` (`EDermaCategoryListContent` already exists, so it only needs a preview)

**B. Placeholder or invalid previews.** Delete or replace:
- `GreetingPreview` in [`HomeActivity.kt`](hudhudsdk/src/main/java/io/kestrl/hud/sdk/ui/homescreen/HomeActivity.kt) and [`PrayerTimeActivity.kt`](hudhudsdk/src/main/java/io/kestrl/hud/sdk/ui/prayer_time/PrayerTimeActivity.kt): Activity-file previews. Delete them (`WelcomeTopBar` has its own preview).
- `SummaryActivitiesPreview` (empty body) and `PrayerTimeCardPreview` in `PrayerTimeHomeCard.kt` (commented-out body): replace with real Tier 1/2 previews backed by `HomePreviewData`.

**C. Copy-pasted state siblings.** Consolidate into one provider per composable:
- Aqiqah: Basket (3), BookingDetail (3), Package (3), HistoryBooking (2), Main (2), `ProgressTimelineSheet` (3)
- Quran: `QuranScreen` surah/juz × loading/content (4), `QuranFavouriteScreen` (3), `QuranSearchScreen` (3), `QuranSurahScreen` content + AllSurah sheet (2+2), `QuranTranslationContent` VerseItem (4) + content (2), `QuranMushafContent` (2)
- Masjid: `MasjidSearchScreen` (3), GPS button (2)
- Theme: `SwitchWithLabel` (2), `AppDialog` (2)
- Sadaqah: `SadaqahMainScreen` (3)

**D. Missing scenarios on screens that already have previews.** Add them during the consolidation:
- Payment history cards (Zakat, Sadaqah, Aqiqah): add `long` (long recipient name, large amount) and keep font scale.
- Review screens (Zakat, Aqiqah, ReviewDonate): add `isLoading = true` (confirm button busy) and many-names-expanded.
- List screens (Quran, Doa, Masjid search, eDerma): make sure Loading, Empty, and Content all exist.
- Home: `ErrorBanner` already exists. Add `QuranBookmarkContent` empty (no bookmark) and loading.

## 3. Execution order (one commit per feature, payments first)

1. **Standard doc:** add §1 to [`AGENTS.md`](AGENTS.md) §Previews and to [`docs/superpowers/specs/2026-11-23-compose-preview-design.md`](docs/superpowers/specs/2026-11-23-compose-preview-design.md) as "Coverage standard". Create `docs/superpowers/plans/2026-11-24-preview-coverage.md` with the §2 audit as checklists.
2. **Cleanup (group B):** delete the Activity previews and fix the placeholder previews.
3. **Payments:** Zakat, Sadaqah (including ReviewDonate, EDermaSearch, EdermaCategoryList), Aqiqah. Consolidate group C, add group D scenarios, extract `Content` for group A Sadaqah screens.
4. **Home + Prayer time:** extract `XContent` for the prayer screens, create `PrayerTimePreviewData`, and preview the main `PrayerTimesScreen` with devices.
5. **Quran:** provider consolidation plus the missing Loading/Empty states.
6. **Doa, Islamic calendar, Dhikr, Masjid, Qiblat calibration, Settings:** extract `XContent`, create a `<Feature>PreviewData` for each, add providers.
7. **common + theme:** one provider per leaf covering its variants (`SwitchWithLabel`, `AppDialog`, `CustomDialog`, `RightAlignedAmountField` empty/filled/error, `EmptyContent`, `NoResultsFound`).

**Verify each step:** `:hudhudsdk:compileDebugKotlin` and `:app:compileDebugKotlin`. Grep must find no `GreetingPreview` and no `Preview()` with an empty body. Each Tier 1 file should have exactly one provider-driven preview function, plus an optional devices preview. Spot-render the main preview per feature in Studio.

## 4. Definition of done per composable

- Tier is classified correctly. Root, Activity, and ViewModel holders are not previewed.
- Every layout-changing state from §1.2 is present, through one provider.
- Fixtures come from `<Feature>PreviewData`, with no inline DTOs.
- Annotations follow §1.3, and the preview is `private`.
- No new `LocalInspectionMode` checks inside a screen.

## Out of scope

- Full MVI (`State` / `Action` / `Event`) migration. Only the minimal stateless `XContent` extraction needed for previews is included.
- Screenshot tests (the separate Phase 5 Roborazzi plan) and lint guardrails (Phase 6).
- Visual or behavior changes to production UI.
