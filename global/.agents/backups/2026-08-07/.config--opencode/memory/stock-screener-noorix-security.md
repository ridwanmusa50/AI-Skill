# Stock Screener App — Noorix Security Integration (Session 2026-07-16)

## Architecture decisions
- **AAR vendoring**: Noorix Security SDK consumed via 4 AARs in `app/libs/noorix-security/` (flatDir fileTree), not mavenLocal. Transitive deps redeclared in `libs.versions.toml` (`noorix-androidx-annotation`, `noorix-kxml2`, `noorix-play-integrity`). ProGuard consumer rules from each AAR's `proguard.txt` were merged into `app/proguard-rules.pro` manually because flatDir AARs do not auto-merge consumer rules.
- **`.gitignore`**: `*.aar` is globally ignored; added `!app/libs/noorix-security/*.aar` whitelist exception so vendored AARs are committed.
- **Config loading**: `StockScreenerApp.onCreate()` loads `assets/noorix-security.xml` via `SecurityConfigLoader.load(this)` → `toNoorixConfig()` → `NoorixSecurity.Builder.action(type, action)` loop. The Builder does NOT auto-load XML; without explicit loading, `NoorixConfig.defaultConfig()` applies (EMULATOR→EXIT), causing loop-kill on emulators.
- **XML config**: `addTrustedInstallerPackage` (package names) is supported; `addTrustedInstallerSigner` (SHA-256) is NOT — parser throws IllegalArgumentException.
- **Navigation**: Added `Screen.SecurityGate` between Splash and Dashboard. Splash → SecurityGate → Dashboard.

## Known SDK issues (upstream, not fixable from host app)
- `ScreenMirroringDetector` false-positive on emulator: `MediaRouter.getSelectedRoute(ROUTE_TYPE_LIVE_VIDEO)` returns non-"default" route on emulator virtual display. Fixed in AAR v0.1.0 updated 2026-07-16 (integrity AAR 92808→94526 bytes).
- `SecurityConfigLoader.load()` and `packageManager.getPackageInfo()` run sync on main thread in `Application.onCreate` — perf concern for cold start.

## Secrets concern (unresolved)
- `values.properties` contains real `SIGN_PW` and `API_ACCESS_KEY`; `README.md:24-26` documents those exact values. Both in git history. Need rotation.

## Build commands
- Compile: `.\gradlew.bat :app:compileDevDevelopmentDebugKotlin`
- Test: `.\gradlew.bat testDevDevelopmentDebugUnitTest connectedDevDevelopmentDebugAndroidTest`
- Clean lint cache lock: `.\gradlew.bat --stop` then `Remove-Item -Recurse -Force app\build\intermediates\lint-cache`

## 4-axis review results (2026-07-16)
- Performance: 6 findings (main-thread XML parse, collectAsState vs collectAsStateWithLifecycle, regex recompile in scrub(), LaunchedEffect key, sync registerAll)
- Security: 2 Minor (scrub not applied to UI event list; logcat readable on rooted devices)
- Tests: No test deps present (MockK/Turbine/coroutine-test missing); SecurityGateViewModel not injectable (static NoorixSecurity.assess)
- Dead code: 4 unused noorixSecurity* version refs in libs.versions.toml (AARs use fileTree not Maven coords)
