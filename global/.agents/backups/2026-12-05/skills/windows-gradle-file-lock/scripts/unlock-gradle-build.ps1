#Requires -Version 5.1
<#
.SYNOPSIS
  Recover Windows Gradle/Android builds when clean/compile cannot delete jars.

.DESCRIPTION
  Not a source bug. Gradle, Android Studio, or an IDE Java process still has
  files open under */build/intermediates (classes.jar, R.jar, …).

  1. Stop Gradle daemons (releases most locks).
  2. Ask Windows Restart Manager which PID has the jar open (Studio / Kotlin LS / …).
  3. Clean only the locked modules, then optionally retry the original task.

.PARAMETER Modules
  Gradle paths such as :retail or :digital-onboarding:about-you.

.PARAMETER ErrorText
  Paste (or pipe) the Gradle failure log. Locked modules/files are parsed from it.

.PARAMETER RetryTask
  Gradle task to run after a successful clean, e.g. :retail:assembleDevelopDebug.

.PARAMETER SkipClean
  Only stop daemons and show who holds the lock.

.PARAMETER StopLockers
  After reporting, stop the locking PIDs (Gradle/Kotlin LS/Studio), force-delete
  those modules' build\ folders, then Gradle clean. Never kills this shell or
  the parent Cursor/VS Code process.

.EXAMPLE
  powershell.exe -File unlock-gradle-build.ps1 -ErrorText $log
  powershell.exe -File unlock-gradle-build.ps1 -Modules ':retail' -StopLockers
#>
[CmdletBinding()]
param(
    [string[]]$Modules,
    [string]$ErrorText,
    [string]$RetryTask,
    [switch]$SkipClean,
    [switch]$StopLockers
)

# -File + array -Modules sometimes drops trailing [switch]; accept explicit forms.
if (-not $StopLockers) {
    if ($env:UNLOCK_GRADLE_STOP_LOCKERS -match '^(1|true|yes)$') { $StopLockers = $true }
    if ($Modules | Where-Object { $_ -match '^[-/]?StopLockers$' }) {
        $StopLockers = $true
        $Modules = @($Modules | Where-Object { $_ -notmatch '^[-/]?StopLockers$' })
    }
}

$ErrorActionPreference = 'Continue'

function Find-RepoRoot {
    $dir = (Get-Location).Path
    while ($dir) {
        if ((Test-Path (Join-Path $dir 'gradlew.bat')) -or (Test-Path (Join-Path $dir 'gradlew'))) {
            return $dir
        }
        $parent = Split-Path $dir -Parent
        if ($parent -eq $dir) { break }
        $dir = $parent
    }
    return (Get-Location).Path
}

function ConvertTo-GradleModule {
    param([string]$Value)
    $v = $Value.Trim().Trim("'").Trim('"')
    if (-not $v) { return $null }

    # ':foo:bar:clean' / ':foo:bar:compileDebugKotlin' → ':foo:bar'
    if ($v -match '^:') {
        $parts = $v.TrimStart(':') -split ':'
        if ($parts.Count -ge 2 -and (
                $parts[-1] -match '^(clean|build|check|lint|test|assemble|bundle|compile|process|package|merge|generate|transform|dex|shrink|minify)'
            )) {
            return ':' + (($parts[0..($parts.Count - 2)]) -join ':')
        }
        return $v
    }

    # Windows path …\<module>\build\intermediates\...
    $normalized = $v -replace '/', '\'
    if ($normalized -match '(?i)[\\/]build[\\/]') {
        $beforeBuild = ($normalized -split '(?i)[\\/]build[\\/]')[0]
        $root = Find-RepoRoot
        $rel = $beforeBuild
        if ($beforeBuild.StartsWith($root, [System.StringComparison]::OrdinalIgnoreCase)) {
            $rel = $beforeBuild.Substring($root.Length).TrimStart('\', '/')
        }
        $rel = $rel -replace '\\', ':' -replace '/', ':'
        $rel = $rel.Trim(':')
        if ($rel) { return ":$rel" }
    }

    # 'foo/bar' or 'foo\bar'
    $fromPath = ($v -replace '[\\/]', ':').Trim(':')
    if ($fromPath) { return ":$fromPath" }
    return $null
}

function Get-LockedFilesFromErrorText {
    param([string]$Text)
    $files = New-Object System.Collections.Generic.HashSet[string]
    if ([string]::IsNullOrWhiteSpace($Text)) { return @() }
    foreach ($m in [regex]::Matches($Text, '(?i)((?:[A-Za-z]:)[\\/][^\r\n'']+?\.(?:jar|aar|apk|dex))')) {
        $p = $m.Groups[1].Value -replace '/', '\'
        [void]$files.Add($p)
    }
    return @($files)
}

function Get-JarsForModules {
    param([string]$Root, [string[]]$GradleModules)
    $jars = New-Object System.Collections.Generic.HashSet[string]
    foreach ($mod in $GradleModules) {
        $rel = ($mod.TrimStart(':') -replace ':', '\')
        $build = Join-Path $Root (Join-Path $rel 'build')
        if (-not (Test-Path $build)) { continue }
        Get-ChildItem -LiteralPath $build -Recurse -File -ErrorAction SilentlyContinue |
            Where-Object { $_.Name -match '^(classes|R|resources)\.jar$' } |
            ForEach-Object { [void]$jars.Add($_.FullName) }
    }
    return @($jars)
}

function Get-ProcessLabel {
    param($CimProcess)
    if (-not $CimProcess) { return 'unknown' }
    $cmd = [string]$CimProcess.CommandLine
    $name = [string]$CimProcess.Name
    if ($name -match 'studio64|AndroidStudio') { return 'Android Studio' }
    if ($name -match 'idea64') { return 'IntelliJ IDEA' }
    if ($cmd -match 'AndroidStudio|studio64') { return 'Android Studio (Java)' }
    if ($cmd -match 'org\.javacs\.kt|KotlinLanguageServer') { return 'Cursor Kotlin language server' }
    if ($cmd -match 'jdt\.ls') { return 'Java language server (Cursor/VS Code)' }
    if ($cmd -match 'badsyntax\.gradle') { return 'Cursor Gradle extension' }
    if ($cmd -match 'GradleDaemon') { return 'Gradle daemon' }
    if ($cmd -match 'kotlin-daemon|kotlin\.daemon') { return 'Kotlin compiler daemon' }
    if ($name -match 'Cursor|Code') { return $name }
    return "$name"
}

function Ensure-RestartManagerType {
    if ('RmFileLock' -as [type]) { return }
    Add-Type -Language CSharp -TypeDefinition @'
using System;
using System.Runtime.InteropServices;
using System.Diagnostics;
using System.Collections.Generic;

public static class RmFileLock {
    private const int CchRmMaxAppName = 255;
    private const int CchRmMaxSvcName = 63;
    private const int ERROR_MORE_DATA = 234;

    [StructLayout(LayoutKind.Sequential)]
    struct RM_UNIQUE_PROCESS {
        public int dwProcessId;
        public System.Runtime.InteropServices.ComTypes.FILETIME ProcessStartTime;
    }

    [StructLayout(LayoutKind.Sequential, CharSet = CharSet.Unicode)]
    struct RM_PROCESS_INFO {
        public RM_UNIQUE_PROCESS Process;
        [MarshalAs(UnmanagedType.ByValTStr, SizeConst = CchRmMaxAppName + 1)]
        public string strAppName;
        [MarshalAs(UnmanagedType.ByValTStr, SizeConst = CchRmMaxSvcName + 1)]
        public string strServiceShortName;
        public uint ApplicationType;
        public uint AppStatus;
        public uint TSSessionId;
        [MarshalAs(UnmanagedType.Bool)]
        public bool bRestartable;
    }

    [DllImport("rstrtmgr.dll", CharSet = CharSet.Unicode)]
    static extern int RmStartSession(out uint pSessionHandle, int dwSessionFlags, string strSessionKey);

    [DllImport("rstrtmgr.dll")]
    static extern int RmEndSession(uint pSessionHandle);

    [DllImport("rstrtmgr.dll", CharSet = CharSet.Unicode)]
    static extern int RmRegisterResources(
        uint pSessionHandle, uint nFiles, string[] rgsFilenames,
        uint nApplications, IntPtr rgApplications, uint nServices, string[] rgsServiceNames);

    [DllImport("rstrtmgr.dll")]
    static extern int RmGetList(
        uint dwSessionHandle, out uint pnProcInfoNeeded, ref uint pnProcInfo,
        [In, Out] RM_PROCESS_INFO[] rgAffectedApps, ref uint lpdwRebootReasons);

    public static int[] GetLockingPids(string[] files) {
        uint handle;
        string key = Guid.NewGuid().ToString();
        int res = RmStartSession(out handle, 0, key);
        if (res != 0) return new int[0];
        try {
            res = RmRegisterResources(handle, (uint)files.Length, files, 0, IntPtr.Zero, 0, null);
            if (res != 0) return new int[0];
            uint needed = 0;
            uint n = 0;
            uint reboot = 0;
            res = RmGetList(handle, out needed, ref n, null, ref reboot);
            if (res != ERROR_MORE_DATA && needed == 0) return new int[0];
            RM_PROCESS_INFO[] arr = new RM_PROCESS_INFO[needed];
            n = needed;
            res = RmGetList(handle, out needed, ref n, arr, ref reboot);
            if (res != 0) return new int[0];
            List<int> pids = new List<int>();
            for (int i = 0; i < n; i++) {
                int pid = arr[i].Process.dwProcessId;
                if (!pids.Contains(pid)) pids.Add(pid);
            }
            return pids.ToArray();
        } finally {
            RmEndSession(handle);
        }
    }
}
'@
}

function Get-LockingProcessesForFiles {
    param([string[]]$Files)
    $existing = @($Files | Where-Object { $_ -and (Test-Path -LiteralPath $_) } | Select-Object -Unique)
    if ($existing.Count -eq 0) { return @() }

    Ensure-RestartManagerType
    $pids = [RmFileLock]::GetLockingPids([string[]]$existing)
    $rows = @()
    foreach ($procId in $pids) {
        $cim = Get-CimInstance Win32_Process -Filter "ProcessId=$procId" -ErrorAction SilentlyContinue
        $rows += [pscustomobject]@{
            Pid       = $procId
            Name      = $(if ($cim) { $cim.Name } else { '?' })
            Label     = Get-ProcessLabel $cim
            Command   = $(if ($cim) { $cim.CommandLine } else { $null })
        }
    }

    if ($rows.Count -eq 0) {
        $handle = Get-Command handle.exe -ErrorAction SilentlyContinue
        if ($handle) {
            Write-Host 'Restart Manager returned no PIDs; trying handle.exe...'
        }
    }
    return $rows
}

function Get-ProtectedPids {
    $protected = New-Object System.Collections.Generic.HashSet[int]
    [void]$protected.Add($PID)
    $walk = $PID
    for ($i = 0; $i -lt 8; $i++) {
        $cim = Get-CimInstance Win32_Process -Filter "ProcessId=$walk" -ErrorAction SilentlyContinue
        if (-not $cim) { break }
        [void]$protected.Add([int]$cim.ProcessId)
        if ($cim.Name -match '^(Cursor|Code|Code - Insiders)\.exe$') { break }
        if (-not $cim.ParentProcessId -or $cim.ParentProcessId -eq 0) { break }
        $walk = [int]$cim.ParentProcessId
    }
    return $protected
}

function Write-LockReport {
    param($Rows, [string[]]$Files)
    Write-Host "`nWho holds the lock (Restart Manager):" -ForegroundColor Yellow
    if ($Files.Count -gt 0) {
        Write-Host ("  Files checked: {0}" -f $Files.Count)
        $Files | Select-Object -First 8 | ForEach-Object { Write-Host "    $_" }
        if ($Files.Count -gt 8) { Write-Host ("    ... +{0} more" -f ($Files.Count - 8)) }
    }
    if (-not $Rows -or $Rows.Count -eq 0) {
        Write-Host '  (no process currently reported as locking those files)'
        return
    }
    foreach ($r in $Rows) {
        Write-Host ("  PID {0,-7}  {1,-36}  {2}" -f $r.Pid, $r.Label, $r.Name)
    }
    Write-Host ''
    Write-Host 'To release:'
    Write-Host '  Android Studio  -> stop the build, or quit Studio (PID above)'
    Write-Host '  Kotlin LS       -> Cursor Command Palette -> Developer: Reload Window'
    Write-Host '  Or re-run this script with -StopLockers'
}

function Stop-ReportedLockers {
    param($Rows)
    $protected = Get-ProtectedPids
    foreach ($r in $Rows) {
        $lockerPid = [int]$r.Pid
        if ($protected.Contains($lockerPid)) {
            Write-Host "  skip PID $lockerPid ($($r.Label)) - this editor session"
            continue
        }
        Write-Host "  stopping PID $lockerPid ($($r.Label))" -ForegroundColor Cyan
        Stop-Process -Id $lockerPid -Force -ErrorAction SilentlyContinue
    }
}

function Get-ModulesFromErrorText {
    param([string]$Text)
    $found = New-Object System.Collections.Generic.HashSet[string]
    if ([string]::IsNullOrWhiteSpace($Text)) { return @() }

    foreach ($m in [regex]::Matches($Text, ':([\w.-]+(?::[\w.-]+)+):(clean|compile\w+|bundle\w+|process\w+|package\w+|assemble\w+|test\w+)')) {
        [void]$found.Add(':' + $m.Groups[1].Value)
    }
    foreach ($m in [regex]::Matches($Text, '(?i)((?:[A-Za-z]:)?[\\/][^\r\n]*?[\\/]build[\\/](?:intermediates|outputs)[^\r\n]*)')) {
        $mod = ConvertTo-GradleModule $m.Groups[1].Value
        if ($mod) { [void]$found.Add($mod) }
    }
    foreach ($m in [regex]::Matches($Text, '(?i)Unable to delete directory ''([^'']+\\build)''')) {
        $mod = ConvertTo-GradleModule ($m.Groups[1].Value + '\intermediates')
        if ($mod) { [void]$found.Add($mod) }
    }
    return @($found)
}

function Stop-GradleDaemons {
    param([string]$Root)
    $env:GRADLE_USER_HOME = Join-Path $env:USERPROFILE '.gradle'
    $wrapper = Join-Path $Root 'gradlew.bat'
    if (Test-Path $wrapper) {
        Write-Host 'Stopping Gradle daemons (wrapper)...'
        & $wrapper --stop
    } elseif (Get-Command gradle -ErrorAction SilentlyContinue) {
        Write-Host 'Stopping Gradle daemons (gradle)...'
        gradle --stop
    }

    $daemons = Get-CimInstance Win32_Process -Filter "Name='java.exe' OR Name='javaw.exe'" -ErrorAction SilentlyContinue |
        Where-Object { $_.CommandLine -match 'org\.gradle\.launcher\.daemon\.bootstrap\.GradleDaemon' }
    foreach ($p in $daemons) {
        Write-Host "Stopping leftover GradleDaemon PID $($p.ProcessId)"
        Stop-Process -Id $p.ProcessId -Force -ErrorAction SilentlyContinue
    }
}

function Normalize-GradleModules {
    param([string[]]$Values)
    $out = New-Object System.Collections.Generic.HashSet[string]
    foreach ($raw in @($Values)) {
        if (-not $raw) { continue }
        foreach ($piece in ($raw -split ',')) {
            $c = ConvertTo-GradleModule $piece
            if ($c) { [void]$out.Add($c) }
        }
    }
    return @($out)
}

function Remove-ModuleBuildDirs {
    param([string]$Root, [string[]]$GradleModules)
    Write-Host "`n== Force-remove module build dirs ==" -ForegroundColor Cyan
    $anyLeft = $false
    foreach ($mod in (Normalize-GradleModules $GradleModules)) {
        $rel = ($mod.TrimStart(':') -replace ':', '\')
        $build = Join-Path $Root (Join-Path $rel 'build')
        if (-not (Test-Path -LiteralPath $build)) {
            Write-Host "  already gone: $mod"
            continue
        }
        Remove-Item -LiteralPath $build -Recurse -Force -ErrorAction SilentlyContinue
        if (Test-Path -LiteralPath $build) {
            Write-Host "  STILL LOCKED: $build" -ForegroundColor Red
            $anyLeft = $true
        } else {
            Write-Host "  removed: $mod"
        }
    }
    return -not $anyLeft
}

function Invoke-ModuleClean {
    param([string]$Root, [string[]]$GradleModules)
    $env:GRADLE_USER_HOME = Join-Path $env:USERPROFILE '.gradle'
    $wrapper = Join-Path $Root 'gradlew.bat'
    if (-not (Test-Path $wrapper)) {
        Write-Error "No gradlew.bat in $Root"
        return 1
    }
    $tasks = @(Normalize-GradleModules $GradleModules | ForEach-Object { "$_`:clean" })
    Write-Host ("Cleaning: {0}" -f ($tasks -join ' '))
    & $wrapper @tasks --no-daemon
    return $LASTEXITCODE
}

# --- main ---
$root = Find-RepoRoot
Set-Location $root
Write-Host "Repo: $root"

$moduleSet = New-Object System.Collections.Generic.HashSet[string]
foreach ($m in (Normalize-GradleModules $Modules)) { [void]$moduleSet.Add($m) }
foreach ($m in (Get-ModulesFromErrorText $ErrorText)) {
    [void]$moduleSet.Add($m)
}
$lockedFiles = New-Object System.Collections.Generic.HashSet[string]
foreach ($f in (Get-LockedFilesFromErrorText $ErrorText)) { [void]$lockedFiles.Add($f) }
if (-not $ErrorText -and -not $Modules) {
    $clip = $null
    try { $clip = Get-Clipboard -Raw -ErrorAction SilentlyContinue } catch { }
    if ($clip) {
        foreach ($m in (Get-ModulesFromErrorText $clip)) { [void]$moduleSet.Add($m) }
        foreach ($f in (Get-LockedFilesFromErrorText $clip)) { [void]$lockedFiles.Add($f) }
        if ($moduleSet.Count -gt 0) { Write-Host 'Parsed modules from clipboard.' }
    }
}

Write-Host "`n== 1. Stop Gradle daemons =="
Stop-GradleDaemons -Root $root

foreach ($f in (Get-JarsForModules -Root $root -GradleModules @($moduleSet))) {
    [void]$lockedFiles.Add($f)
}

Write-Host "`n== 2. Who holds the lock =="
$lockRows = @(Get-LockingProcessesForFiles -Files @($lockedFiles))
Write-LockReport -Rows $lockRows -Files @($lockedFiles)
if ($StopLockers) {
    if ($lockRows.Count -gt 0) {
        Write-Host "`n== 2b. Stopping lockers (-StopLockers) =="
        Stop-ReportedLockers -Rows $lockRows
        Start-Sleep -Seconds 2
        $lockRows = @(Get-LockingProcessesForFiles -Files @($lockedFiles))
        Write-LockReport -Rows $lockRows -Files @($lockedFiles)
    } else {
        Write-Host "`n== 2b. -StopLockers set but no PIDs reported; will still force-remove build dirs =="
    }
    if ($moduleSet.Count -gt 0) {
        [void](Remove-ModuleBuildDirs -Root $root -GradleModules @($moduleSet))
    }
}

if ($SkipClean) { exit 0 }

Write-Host "`n== 3. Clean locked modules =="
if ($moduleSet.Count -eq 0) {
    Write-Host 'No modules parsed. Pass -Modules or -ErrorText (the Gradle failure log).'
    Write-Host "Example: -Modules ':retail', ':core:ui'"
    exit 2
}

$code = Invoke-ModuleClean -Root $root -GradleModules @($moduleSet)
if ($code -ne 0) {
    Write-Host "`nClean failed - jars are still locked." -ForegroundColor Red
    $lockRows = @(Get-LockingProcessesForFiles -Files @(Get-JarsForModules -Root $root -GradleModules @($moduleSet)))
    Write-LockReport -Rows $lockRows -Files @($lockedFiles)
    if (-not $StopLockers) {
        Write-Host 'Re-run with -StopLockers to kill the PIDs above (except this Cursor session),'
        Write-Host 'force-remove module build\ dirs, then clean again.'
        exit $code
    }
    # Already killed once — force-remove + one more clean (what agents did manually).
    Write-Host "`n== 3b. Retry: force-remove build dirs + clean ==" -ForegroundColor Yellow
    if ($lockRows.Count -gt 0) {
        Stop-ReportedLockers -Rows $lockRows
        Start-Sleep -Seconds 2
    }
    [void](Remove-ModuleBuildDirs -Root $root -GradleModules @($moduleSet))
    $code = Invoke-ModuleClean -Root $root -GradleModules @($moduleSet)
    if ($code -ne 0) {
        Write-Host 'Still locked after force-remove. Reload Cursor (Developer: Reload Window) or quit Android Studio, then re-run.' -ForegroundColor Red
        exit $code
    }
}

if ($RetryTask) {
    $env:GRADLE_USER_HOME = Join-Path $env:USERPROFILE '.gradle'
    Write-Host "`nRetrying $RetryTask --no-daemon"
    & (Join-Path $root 'gradlew.bat') $RetryTask --no-daemon
    exit $LASTEXITCODE
}

Write-Host "`nClean succeeded. Rebuild with --no-daemon if locks keep returning."
exit 0
