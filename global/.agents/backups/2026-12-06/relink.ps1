<#
.SYNOPSIS
  Rebuilds the single-source-of-truth links for AI agent configuration.

.DESCRIPTION
  Canonical sources live under ~/.agents. Every other tool location is a
  hardlink, a junction, or a generated copy produced by this script.

  Run this after editing a canonical file if a link may have broken — some
  editors save by replacing the file, which silently detaches a hardlink.

.EXAMPLE
  pwsh ~/.agents/relink.ps1
  pwsh ~/.agents/relink.ps1 -WhatIf
#>
[CmdletBinding(SupportsShouldProcess)]
param()

$ErrorActionPreference = 'Stop'

$Home_        = $env:USERPROFILE
$AgentsRoot   = Join-Path $Home_ '.agents'
$GlobalRules  = Join-Path $AgentsRoot 'AGENTS.md'
$SkillStore   = Join-Path $AgentsRoot 'skills'
$AndroidRules = Join-Path $Home_ 'StudioProjects\ANDROID_RULES.md'

# Projects that inherit the Android stack rules.
$AndroidProjects = @(
    'atlas-retail-app-android'
    'hud-android'
    'rapidz-pay-android'
    'release-hud-android'
)

function Write-Step($msg) { Write-Host "  $msg" }

function Set-HardLink {
    param([string]$Path, [string]$Target)
    if (-not (Test-Path $Target)) { throw "Missing canonical source: $Target" }
    $dir = Split-Path $Path -Parent
    if (-not (Test-Path $dir)) { New-Item -ItemType Directory -Force -Path $dir | Out-Null }

    if (Test-Path $Path) {
        # Already the same file? Nothing to do.
        if ((Get-Item $Path -Force).Length -eq (Get-Item $Target -Force).Length -and
            (Get-FileHash $Path).Hash -eq (Get-FileHash $Target).Hash -and
            ((fsutil hardlink list $Path) -join "`n") -match [regex]::Escape((Split-Path $Target -Leaf))) {
            Write-Step "ok      $Path"
            return
        }
        if (-not $PSCmdlet.ShouldProcess($Path, 'replace with hardlink')) { return }
        Remove-Item $Path -Force
    }
    if (-not $PSCmdlet.ShouldProcess($Path, 'create hardlink')) { return }
    New-Item -ItemType HardLink -Path $Path -Target $Target | Out-Null
    Write-Step "linked  $Path"
}

function Set-Junction {
    param([string]$Path, [string]$Target)
    if (-not (Test-Path $Target)) { throw "Missing canonical source: $Target" }
    $dir = Split-Path $Path -Parent
    if (-not (Test-Path $dir)) { New-Item -ItemType Directory -Force -Path $dir | Out-Null }

    if (Test-Path $Path) {
        $item = Get-Item $Path -Force
        if ($item.LinkType -eq 'Junction' -and $item.Target -contains $Target) {
            Write-Step "ok      $Path"
            return
        }
        if (-not $PSCmdlet.ShouldProcess($Path, 'replace with junction')) { return }
        if ($item.LinkType) { Remove-Item $Path -Force } else { Remove-Item $Path -Recurse -Force }
    }
    if (-not $PSCmdlet.ShouldProcess($Path, 'create junction')) { return }
    New-Item -ItemType Junction -Path $Path -Target $Target | Out-Null
    Write-Step "junction $Path"
}

# Cursor reads .mdc rule files with YAML frontmatter, so these can't be plain
# hardlinks of the markdown source — they are regenerated from it instead.
function Write-CursorRule {
    param(
        [string]$Path,
        [string]$Source,
        [string]$Description,
        [string]$SourceLabel
    )
    if (-not (Test-Path $Source)) { Write-Step "skip    $Path (no source: $Source)"; return }

    # .NET I/O throughout: Windows PowerShell's Get-Content/Set-Content assume the
    # ANSI codepage for BOM-less files (mangling em dashes) and prepend a BOM on
    # write, which breaks the YAML frontmatter parser.
    $body = [System.IO.File]::ReadAllText($Source)
    $content = @"
---
description: $Description
alwaysApply: true
---

<!-- GENERATED FILE - DO NOT EDIT.
     Source: $SourceLabel
     Regenerate: pwsh ~/.agents/relink.ps1 -->

$body
"@

    $dir = Split-Path $Path -Parent
    if (-not (Test-Path $dir)) { New-Item -ItemType Directory -Force -Path $dir | Out-Null }

    if ((Test-Path $Path) -and [System.IO.File]::ReadAllText($Path) -eq $content) {
        Write-Step "ok      $Path"
        return
    }
    if (-not $PSCmdlet.ShouldProcess($Path, 'regenerate cursor rule')) { return }
    [System.IO.File]::WriteAllText($Path, $content, (New-Object System.Text.UTF8Encoding($false)))
    Write-Step "wrote   $Path"
}

Write-Host "`nGlobal rules -> tool locations (hardlink)" -ForegroundColor Cyan
Set-HardLink -Path (Join-Path $Home_ '.config\opencode\AGENTS.md') -Target $GlobalRules
Set-HardLink -Path (Join-Path $Home_ '.claude\CLAUDE.md')          -Target $GlobalRules
Set-HardLink -Path (Join-Path $Home_ '.codex\AGENTS.md')           -Target $GlobalRules
Set-HardLink -Path (Join-Path $Home_ '.config\opencode\ollama-config.json') `
             -Target (Join-Path $AgentsRoot 'ollama-config.json')

Write-Host "`nGlobal rules -> Cursor user rules (generated)" -ForegroundColor Cyan
Write-CursorRule -Path (Join-Path $Home_ '.cursor\rules\00-global.mdc') `
                 -Source $GlobalRules `
                 -Description 'Global agent rules - precedence, engineer workflow, safety, CodeGraph' `
                 -SourceLabel '~/.agents/AGENTS.md'

Write-Host "`nSkill store -> tool locations (junction)" -ForegroundColor Cyan
Set-Junction -Path (Join-Path $Home_ '.cursor\skills')          -Target $SkillStore
Set-Junction -Path (Join-Path $Home_ '.claude\skills')          -Target $SkillStore
Set-Junction -Path (Join-Path $Home_ '.config\opencode\skills') -Target $SkillStore
# Codex links per-skill so its vendored .system folder survives.
Get-ChildItem $SkillStore -Directory | ForEach-Object {
    Set-Junction -Path (Join-Path $Home_ ".codex\skills\$($_.Name)") -Target $_.FullName
}

Write-Host "`nAndroid stack rules -> projects (generated)" -ForegroundColor Cyan
foreach ($p in $AndroidProjects) {
    $root = Join-Path $Home_ "StudioProjects\$p"
    if (-not (Test-Path $root)) { Write-Step "skip    $p (not found)"; continue }
    Write-CursorRule -Path (Join-Path $root '.cursor\rules\10-android-stack.mdc') `
                     -Source $AndroidRules `
                     -Description 'Android engineering rules for the StudioProjects tree - framework detection, platform currency, architecture, testing' `
                     -SourceLabel '~/StudioProjects/ANDROID_RULES.md'
}

Write-Host "`nDone.`n" -ForegroundColor Green
