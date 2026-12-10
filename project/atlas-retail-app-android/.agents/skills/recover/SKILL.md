---
name: recover
description: When a Gradle build, Koin crash, or test fails, diagnose the failure type before responding. Maps Atlas-specific failure modes to targeted fix, hard reset, or architectural rethink.
---

Not every problem is a bug. Not every bug needs more prompting.

This skill diagnoses **what type of failure** you have first, then prescribes the correct response. For this project, many failures are environmental (Gradle auth, Koin scope, flavor mismatch) — not logic bugs.

**Read `.agents/skills/recover/SKILL.md` when build or runtime fails after AI-assisted changes.**

---

## Step 1 — Describe What Went Wrong

Ask (or infer from context):

```
What went wrong?
- Expected: [behavior]
- Actual: [error message / crash / wrong UI]
- Command run: [e.g. ./gradlew :retail:assembleDevelopDebug]
- Fix attempts so far: [count]
- Flavor / module: [develop/sit/uat/prod, :retail vs journey module]
```

The number of failed fix attempts matters — 3+ attempts in one session often means Failure Mode 2.

---

## Step 2 — Identify the Failure Mode

### Failure Mode 1 — Specific thing is broken

**Signs:** Isolated error, rest of project works, first or second fix attempt, clear stack trace.

**Response:** Targeted fix → Step 3A.

### Failure Mode 2 — Session has gone wrong

**Signs:** Multiple patches, tangled code, unclear original problem, context full of failed attempts.

**Response:** Hard reset → Step 3B. Use `/remember save` before ending.

### Failure Mode 3 — Foundation is wrong

**Signs:** Code runs but behavior is fundamentally wrong — wrong module, wrong Koin scope, wrong journey pattern, misunderstood Backbase SDK API.

**Response:** Rethink → Step 3C. Re-run `/architect` before rebuilding.

---

## Atlas-Specific Failure Catalog

Match the error first. Many failures have known causes:

### Gradle / Build failures

| Error / Symptom | Likely cause | Fix direction |
|-----------------|--------------|---------------|
| `Could not resolve` Backbase artifacts | Missing JFrog credentials | Add `backbaseRepoUsername`, `backbaseRepoPassword` to `~/.gradle/gradle.properties` (see `README.md`) |
| JitPack / Kestrl / WiseAI resolve fail | Missing tokens | `kestrlJitPackAuthToken`, `wiseaiRepoUsername` in gradle.properties |
| Configuration cache error | Stale `.gradle` state | `./gradlew clean` or delete `.gradle/configuration-cache` |
| Duplicate class / journey conflict | Local module + Maven artifact both present | Check `retail/build.gradle.kts` exclusions |
| Wrong flavor SDK (Entrust/Promon) | Building `prod` vs `uat` vs `1rtDev` | Match flavor to intended environment |
| `FileSystemException` / `Couldn't delete` … `being used by another process` on `classes.jar`, `R.jar`, or `build/intermediates/**` | Windows file lock — Gradle daemon / Android Studio / parallel `./gradlew` holding outputs | **Not a code bug.** Run recovery below (do not patch source). |

#### Windows file-lock recovery (recurring on this machine)

**Use the `windows-gradle-file-lock` skill** (`~/.agents/skills/windows-gradle-file-lock/SKILL.md`). Run its script — do not patch source.

Match any of:
- `java.nio.file.FileSystemException: ... The process cannot access the file because it is being used by another process`
- `Couldn't delete .../R.jar` or `.../classes.jar` under `*/build/intermediates/`
- Failed tasks like `:digital-application:application:bundleLibRuntimeToJarDebug`, `:retail:processDevelopDebugResources`

```powershell
$env:GRADLE_USER_HOME = "$env:USERPROFILE\.gradle"
pwsh "$env:USERPROFILE\.agents\skills\windows-gradle-file-lock\scripts\unlock-gradle-build.ps1" -ErrorText @'
<paste Gradle failure>
'@
```

If the script still cannot delete jars, it prints the locking **PID + IDE name**. Ask, then re-run with `-StopLockers` (kills lockers, **force-removes** those modules’ `build\` dirs, then cleans). Prefer `--no-daemon` on the retry assemble. Clean only locked modules, never the whole tree by default.

### Koin failures

| Error | Likely cause | Fix direction |
|-------|--------------|---------------|
| `NoBeanDefFoundException` | Module loaded globally that a journey unloads | Move to journey scope or dynamic load/unload pattern |
| `InstanceCreationException` | Circular dependency or missing binding | Trace Koin module in `RetailAppDependencies.kt` or journey `*Module.kt` |
| Bean not found after navigation | Journey scope destroyed | Ensure dependency is in correct scope; check journey load/unload in Fragment |

Reference: `DuitNowQRJourney.kt` for dynamic module loading pattern.

### Runtime / Auth failures

| Error | Likely cause | Fix direction |
|-------|--------------|---------------|
| Facet ID / identity auth fail | Debug keystore not registered | Log Facet ID from `RetailApplication`, register with Backbase Identity |
| Wrong API endpoint | Wrong flavor config | Check `retail/src/<flavor>/assets/backbase/config.json` |
| `IllegalArgumentException` on navigate | Duplicate navigation | Use `navigateSafe()` from `business-journey-common` |

### Test failures

| Error | Likely cause | Fix direction |
|-------|--------------|---------------|
| JUnit 5 tests not running | Missing `useJUnitPlatform()` | Only `:dashboard-journey`, `:notifications-journey` use JUnit 5 |
| Coroutine test timeout | Missing `StandardTestDispatcher` | Follow pattern in `DashboardViewModelTest.kt` |
| Robolectric config error | Missing `@Config` or SDK | Check existing tests in same module |

---

## Step 3A — Targeted Fix

1. Read **only** the relevant files — stack trace points, not the whole codebase.
   For call-path questions ("who calls this?", "how does X reach Y?") use one
   `codegraph_explore` call with the symbols from the stack trace instead of a
   grep crawl — it returns source + callers + blast radius in a single round-trip.
2. State root cause vs symptom:

```
Root cause: [specific explanation]
Symptom: [what the developer saw]
```

3. Propose a precise fix addressing root cause — not a workaround
4. Verify with the correct command:

```bash
# Module unit tests
./gradlew :retail:testDevelopDebugUnitTest
./gradlew :dashboard-journey:testDebugUnitTest

# Build specific flavor
./gradlew :retail:assembleDevelopDebug
```

If fix fails twice — re-evaluate failure mode (may be Mode 2 or 3).

---

## Step 3B — Hard Reset

```
This session has gone too far to recover by patching.
A fresh session with clear intent will be faster.
```

Save a reset note (or use `/remember save`):

```markdown
## Reset Note — [Feature Name]

### What we were building
[Original goal]

### What went wrong
[How the session went off track]

### What to avoid
[Approaches that failed — e.g. wrong Koin scope, wrong module]

### Starting point for next session
[What to keep, what to discard, correct module/path]
```

```
Next steps:
1. Save reset note / run /remember save
2. End this session
3. Start fresh → /remember restore
4. Re-run /architect with reset note as context
```

---

## Step 3C — Rethink

Name the wrong assumption:

```
Assumed: [e.g. API client goes in retail/domain]
Reality: [e.g. custom APIs belong in custom-client-collection]

The current approach cannot be fixed by patching.
```

Propose correct approach per `AGENTS.md`:

- Journey Law — feature in journey module, not `RetailActivity`
- Koin scope — global vs journey vs dynamic
- Layer separation — View / ViewModel / UseCase
- Backbase SDK first — check SDK before custom implementation

Wait for developer confirmation before rebuilding.

---

## The Principle

Diagnose first. Respond correctly.

- Gradle auth failure → fix credentials, not code
- Koin scope crash → fix module placement, not add try/catch
- Wrong architecture → rethink, not patch

The worst response to a polluted session is more patching.
