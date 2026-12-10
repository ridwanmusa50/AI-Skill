---
name: windows-gradle-file-lock
description: Recovers Windows Gradle/Android builds when clean or compile fails because classes.jar, R.jar, or build/intermediates files are locked by another process. Use when Gradle reports Unable to delete directory, FileSystemException, being used by another process, Couldn't delete classes.jar or R.jar, or failed :*:clean / bundleLibCompileToJar / process*Resources on Windows. Not a source bug — stop daemons, use Restart Manager to show which PID/IDE holds the jar, optionally -StopLockers (kill + force-remove module build dirs), then clean only the locked modules.
---

# Windows Gradle file-lock recovery

**Not a code bug.** Do not patch source, ProGuard, or Gradle scripts for this.

Windows cannot delete/overwrite jars that Gradle, Android Studio, Kotlin LS, or another Java process still has open under `*/build/intermediates/` (usually `classes.jar` or `R.jar`).

## When this is the failure

Match any of:

- `Unable to delete directory '...\build'`
- `Failed to delete some children` / `a process has files open`
- `The process cannot access the file because it is being used by another process`
- `Couldn't delete` … `classes.jar` or `R.jar`
- Failed `:some:module:clean`, `bundleLibCompileToJar*`, `process*Resources`

## Agent procedure (do this, do not invent a code fix)

### 1. Stop Gradle

From the repo root (always set `GRADLE_USER_HOME`):

```powershell
$env:GRADLE_USER_HOME = "$env:USERPROFILE\.gradle"
./gradlew --stop
```

If `./gradlew --stop` is not enough, stop leftover `GradleDaemon` JVMs only (not Android Studio / Cursor).

### 2. See which process has the jar open

The script uses Windows **Restart Manager** (`rstrtmgr.dll`) — no Sysinternals install required — and prints:

```
PID 12345   Android Studio              studio64.exe
PID 12836   Cursor Kotlin language server  java.exe
```

Default: report only. Pass `-StopLockers` to kill those PIDs (never the current Cursor/VS Code session), **then force-delete each locked module’s `build\` folder**, then Gradle clean.

If Restart Manager returns nothing, tell the user to reload Cursor / stop Studio and re-run.

### 3. Clean only the locked modules, then retry

Parse Gradle module paths from the error (`:group:name:clean` or `...\group\name\build\intermediates\...`). Never default to a full-project `clean`.

```powershell
$env:GRADLE_USER_HOME = "$env:USERPROFILE\.gradle"
./gradlew :parsed:module:clean :other:module:clean --no-daemon
```

Prefer rebuilding with `--no-daemon` if locks keep returning:

```powershell
./gradlew :retail:assembleDevelopDebug --no-daemon
```

Skip clean entirely if the user only needs to compile — clean is optional.

## Preferred: run the script

Canonical script (execute it; do not rewrite it):

`~/.agents/skills/windows-gradle-file-lock/scripts/unlock-gradle-build.ps1`

From the Android repo root, pass the failure log or module names:

```powershell
$env:GRADLE_USER_HOME = "$env:USERPROFILE\.gradle"
powershell.exe -File "$env:USERPROFILE\.agents\skills\windows-gradle-file-lock\scripts\unlock-gradle-build.ps1" -ErrorText @'
<paste Gradle failure>
'@

# after you confirm the PID is Studio / Kotlin LS (not this Cursor window):
powershell.exe -File "$env:USERPROFILE\.agents\skills\windows-gradle-file-lock\scripts\unlock-gradle-build.ps1" `
  -Modules ':digital-onboarding:about-you' -StopLockers
```

With `-StopLockers` the script:

1. `gradlew --stop` (+ leftover GradleDaemon JVMs)
2. Restart Manager → PID + IDE name for each locked jar
3. Kill those PIDs (not this Cursor/VS Code session)
4. **Force `Remove-Item -Recurse` each locked module’s `build\` folder** (Gradle clean alone often still fails while jars were held)
5. Gradle clean those modules with `--no-daemon`
6. If clean still fails: kill again → force-remove again → one more clean; then tell user to Reload Window / quit Studio

Without `-StopLockers`: stop daemons, report locks, try clean; if clean fails, **ask** before `-StopLockers`. Do not loop-kill processes.

### Manual fallback (if script clean still fails)

Same sequence agents used successfully when Kotlin LS held `classes.jar`:

```powershell
$env:GRADLE_USER_HOME = "$env:USERPROFILE\.gradle"
./gradlew --stop
Stop-Process -Id <lockerPid> -Force   # from Restart Manager report
Remove-Item -LiteralPath 'path\to\module\build' -Recurse -Force
./gradlew :module:path:clean --no-daemon
```

## Anti-patterns

- Do not “fix” this by changing Kotlin/AGP/Gradle versions.
- Do not `clean` the whole multi-module tree unless the user asked.
- Do not skip `$env:GRADLE_USER_HOME` in agent shells (Backbase creds live there).
- Do not skip force-remove of `build\` after killing lockers — Gradle `:clean` alone is often not enough on Windows.
