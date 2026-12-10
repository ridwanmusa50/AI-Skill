# Cursor sessionStart / workspaceOpen hook — ensure CodeGraph index is ready.
# Reads hook JSON from stdin (required by protocol); writes JSON to stdout.

$ErrorActionPreference = "SilentlyContinue"
[void][Console]::In.ReadToEnd()

$statusPath = Join-Path ".cursor" "codegraph-status.md"
$cursorDir = ".cursor"

function Emit-HookJson([string]$Context) {
    $payload = @{ additional_context = $Context }
    [Console]::Out.WriteLine(($payload | ConvertTo-Json -Compress))
}

function Write-StatusFile([string]$Body) {
    New-Item -ItemType Directory -Force -Path $cursorDir | Out-Null
    Set-Content -Path $statusPath -Value $Body -Encoding UTF8
}

$timestamp = Get-Date -Format "yyyy-MM-dd HH:mm:ss"

if (-not (Get-Command codegraph -ErrorAction SilentlyContinue)) {
    $body = @"
# CodeGraph Session Status

Auto-updated: $timestamp

**Status:** CLI not found on PATH

Install (Windows PowerShell):

    irm https://raw.githubusercontent.com/colbymchenry/codegraph/main/install.ps1 | iex
    codegraph install --target=cursor --yes
    codegraph init

Until installed, fall back to Grep/SemanticSearch/Read.
"@
    Write-StatusFile $body
    Emit-HookJson "CodeGraph CLI not on PATH — use Grep/Read until installed (see .cursor/codegraph-status.md)."
    exit 0
}

if (-not (Test-Path ".codegraph/codegraph.db")) {
    codegraph init 2>&1 | Out-Null
}

codegraph sync -q 2>&1 | Out-Null

$raw = (codegraph status -j 2>&1 | Out-String).Trim()
$active = $false
$files = "?"
$nodes = "?"
$edges = "?"
$pending = 0

try {
    $status = $raw | ConvertFrom-Json
    if ($status.initialized) {
        $active = $true
        $files = $status.fileCount
        $nodes = $status.nodeCount
        $edges = $status.edgeCount
        if ($status.pendingChanges) {
            $pending = $status.pendingChanges.modified + $status.pendingChanges.added + $status.pendingChanges.removed
        }
    }
} catch {
    $active = $false
}

if ($active) {
    $body = @"
# CodeGraph Session Status

Auto-updated: $timestamp

Status: ACTIVE
Files: $files
Nodes: $nodes
Edges: $edges
Pending sync: $pending

## Agent instructions

Use **codegraph_explore** before Grep/file crawls for structure, call paths, and impact analysis.
"@
    Write-StatusFile $body
    Emit-HookJson "CodeGraph ACTIVE ($files files, $nodes symbols). Use codegraph_explore before grep/read for structural questions. Status: .cursor/codegraph-status.md"
} else {
    $body = @"
# CodeGraph Session Status

Auto-updated: $timestamp

**Status:** Index missing or failed — run codegraph init in project root.
"@
    Write-StatusFile $body
    Emit-HookJson "CodeGraph index not ready — run codegraph init, then use codegraph_explore."
}

exit 0
