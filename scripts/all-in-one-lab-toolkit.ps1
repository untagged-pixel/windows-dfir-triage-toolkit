<#
all-in-one-lab-toolkit.ps1

Purpose:
Single PowerShell entry point for the SOC / DFIR lab repo.

What it can do:
- Write / refresh repo docs
- Create sample IOC file
- Run triage-pack.ps1
- Run triage-plus-ioc.ps1
- Open latest artifacts if they exist
- Show git status
- Commit + push changes
- Menu mode if run with no switches

Usage examples:
  .\all-in-one-lab-toolkit.ps1
  .\all-in-one-lab-toolkit.ps1 -SetupDocs
  .\all-in-one-lab-toolkit.ps1 -RunTriage -Zip -BrowserArtifacts
  .\all-in-one-lab-toolkit.ps1 -RunIoc -Zip -BrowserArtifacts -IocFile C:\Lab\workstation-baseline\sample-iocs.txt
  .\all-in-one-lab-toolkit.ps1 -GitQuick -CommitMessage "Update toolkit docs"
#>

[CmdletBinding()]
param(
    [string]$Repo = "C:\Lab\workstation-baseline",
    [switch]$SetupDocs,
    [switch]$CreateSampleIocs,
    [switch]$RunTriage,
    [switch]$RunIoc,
    [switch]$OpenLatest,
    [switch]$GitQuick,
    [switch]$Zip,
    [switch]$BrowserArtifacts,
    [int]$Hours = 24,
    [string]$CaseId = "",
    [string]$IocFile = "",
    [string]$CommitMessage = ""
)

Set-StrictMode -Version Latest
$ErrorActionPreference = "Stop"

function Write-Info([string]$msg) { Write-Host "[*] $msg" }
function Write-Warn([string]$msg) { Write-Host "[!] $msg" }

function Ensure-Dir([string]$Path) {
    if (!(Test-Path $Path)) { New-Item -ItemType Directory -Path $Path -Force | Out-Null }
}

function Get-ScriptsDir { Join-Path $Repo "scripts" }
function Get-DocsDir { Join-Path $Repo "docs" }

function Get-LatestBundle {
    $base = "C:\Lab\triage"
    if (!(Test-Path $base)) { return $null }
    Get-ChildItem $base -Directory -ErrorAction SilentlyContinue |
        Sort-Object LastWriteTime -Descending |
        Select-Object -First 1
}

function Open-IfExists([string]$Path) {
    if (Test-Path $Path) { notepad $Path }
}


function Get-SupportedParamsFromScript {
    param([Parameter(Mandatory=$true)][string]$ScriptPath)

    if (!(Test-Path $ScriptPath)) { return @{} }

    try {
        $cmd = Get-Command $ScriptPath -ErrorAction Stop
        return $cmd.Parameters
    } catch {
        return @{}
    }
}
function Write-Docs {
    Ensure-Dir (Get-DocsDir)

    $readme = @'
# SOC / DFIR Triage Toolkit

PowerShell-based incident triage toolkit for Windows endpoints.

This project automates endpoint evidence collection, generates investigation-ready artifact bundles, and surfaces high-signal indicators to help analysts quickly determine whether suspicious activity requires escalation.

## At a Glance

User runs tool  
â†“  
Endpoint artifacts collected  
â†“  
Evidence bundle created  
â†“  
IOC + heuristic analysis  
â†“  
Investigation outputs generated  
â†“  
Case notes written  

## Architecture Diagram

```mermaid
flowchart TD
    A[Alert or Suspicion] --> B[triage-plus-ioc.ps1 or soc-tools.ps1]
    B --> C[triage-pack.ps1]
    C --> D[Evidence Bundle Created]

    D --> E[meta/highlights.txt]
    D --> F[meta/timeline.csv]
    D --> G[meta/mitre-hints.txt]
    D --> H[meta/intel-todo.txt]
    D --> I[meta/ioc-hits.txt]
    D --> J[meta/case-notes.md]
    D --> K[meta/sha256.csv]

    D --> L[processes/process-binaries.csv]
    D --> M[processes/powershell-suspicious.csv]
    D --> N[persistence/persistence-suspicious.txt]
    D --> O[network/net-tcpconnections.csv]
    D --> P[events/*.evtx]
    D --> Q[browser/*]

    E --> R[Analyst Review]
    F --> R
    G --> R
    H --> R
    I --> R
    J --> R
    K --> R
    L --> R
    M --> R
    N --> R
    O --> R
    P --> R
    Q --> R

    R --> S[Escalate]
    R --> T[Close as Benign]
    R --> U[Continue Investigation]
```

## Key Capabilities

- Windows endpoint artifact collection
- Evidence bundle generation with structured folders
- Suspicious PowerShell detection
- Persistence heuristics detection
- IOC scanning (IP, domain, hash, filename, text)
- Timeline generation for investigation review
- MITRE ATT&CK technique hint mapping
- Automated case notes template generation
- SHA256 evidence integrity hashing

## Core Scripts

### `scripts/triage-pack.ps1`
Primary endpoint triage collector.

### `scripts/triage-plus-ioc.ps1`
Wrapper script that runs triage collection and scans the resulting bundle for IOC matches.

### `scripts/soc-tools.ps1`
Interactive menu launcher for the toolkit.

### `scripts/all-in-one-lab-toolkit.ps1`
Single entry point for setup, execution, and git workflow.

## Example Usage

```powershell
.\scripts\all-in-one-lab-toolkit.ps1 -RunTriage -Zip -BrowserArtifacts
.\scripts\all-in-one-lab-toolkit.ps1 -RunIoc -Zip -BrowserArtifacts -IocFile .\sample-iocs.txt
.\scripts\all-in-one-lab-toolkit.ps1 -SetupDocs -CreateSampleIocs
```

## Evidence Bundle Structure

```text
C:\Lab\triage\<CaseID>_<HOST>_<TIMESTAMP>\

meta\
system\
network\
processes\
persistence\
software\
events\
browser\
```

## Investigation Workflow

1. Generate case ID
2. Run triage collection
3. Review `highlights.txt`
4. Review `timeline.csv`
5. Review `mitre-hints.txt`
6. Review `ioc-hits.txt`
7. Document findings in `case-notes.md`
8. Escalate or close investigation

## Documentation

- [Architecture](docs/architecture.md)
- [Investigation Demo](docs/investigation-demo.md)
'@

    $architecture = @'
# Architecture

## Purpose

The toolkit is designed to reduce time-to-triage on a Windows endpoint by collecting high-value artifacts, surfacing fast indicators, and packaging results into a repeatable case structure.

## Workflow Diagram

```text
Alert / Suspicion
      â†“
soc-tools.ps1 or triage-plus-ioc.ps1
      â†“
triage-pack.ps1
      â†“
Evidence Bundle Created
      â†“
High-Signal Analysis Outputs
      â”œâ”€ highlights.txt
      â”œâ”€ timeline.csv
      â”œâ”€ mitre-hints.txt
      â”œâ”€ intel-todo.txt
      â””â”€ ioc-hits.txt
      â†“
case-notes.md
      â†“
Escalate / Close / Continue Investigation
```
'@

    $demo = @'
# Investigation Demo

## Simulated Scenario

A Windows endpoint triggered suspicion due to possible encoded PowerShell execution and unusual outbound traffic.

## Objective

Collect triage artifacts, review high-signal outputs, and determine whether escalation is required.

## Command Used

```powershell
.\scripts\all-in-one-lab-toolkit.ps1 -RunIoc -Zip -BrowserArtifacts -IocFile .\sample-iocs.txt
```

## Review Sequence

1. Open `meta/highlights.txt`
2. Review `meta\timeline.csv`
3. Review `meta\mitre-hints.txt`
4. Review `meta\ioc-hits.txt`
5. Document findings in `meta\case-notes.md`
'@

    Set-Content -Path (Join-Path $Repo "README.md") -Value $readme -Encoding UTF8
    Set-Content -Path (Join-Path (Get-DocsDir) "architecture.md") -Value $architecture -Encoding UTF8
    Set-Content -Path (Join-Path (Get-DocsDir) "investigation-demo.md") -Value $demo -Encoding UTF8

    Write-Info "Docs written."
}

function Write-SampleIocs {
    $path = Join-Path $Repo "sample-iocs.txt"
    $content = @'
# Example IOC list
ip:8.8.8.8
domain:example.com
text:powershell -enc
filename:evil.ps1
'@
    Set-Content -Path $path -Value $content -Encoding UTF8
    Write-Info "Sample IOC file written: $path"
}

function New-CaseId {
    $d = Get-Date -Format "yyyyMMdd"
    $base = "C:\Lab\triage"
    $n = 1
    if (Test-Path $base) {
        $existing = Get-ChildItem $base -Directory -ErrorAction SilentlyContinue |
            Where-Object { $_.Name -match "^IR-$d-\d{3}_" } |
            Select-Object -ExpandProperty Name
        if ($existing) {
            $nums = $existing | ForEach-Object {
                if ($_ -match "^IR-$d-(\d{3})_") { [int]$matches[1] }
            } | Where-Object { $_ -ne $null }
            if ($nums) { $n = ($nums | Measure-Object -Maximum).Maximum + 1 }
        }
    }
    "IR-{0}-{1:000}" -f $d, $n
}

function Run-Triage {
    $scriptPath = Join-Path (Get-ScriptsDir) "triage-pack.ps1"
    if (!(Test-Path $scriptPath)) { throw "Missing script: $scriptPath" }
    if (-not $CaseId) { $script:CaseId = New-CaseId }

    $supported = Get-SupportedParamsFromScript -ScriptPath $scriptPath
    $params = @{}

    if ($supported.ContainsKey("OutDir")) { $params.OutDir = "C:\Lab\triage" }
    if ($supported.ContainsKey("Hours")) { $params.Hours = $Hours }
    if ($supported.ContainsKey("CaseId")) { $params.CaseId = $CaseId }
    if ($Zip -and $supported.ContainsKey("Zip")) { $params.Zip = $true }
    if ($BrowserArtifacts -and $supported.ContainsKey("BrowserArtifacts")) { $params.BrowserArtifacts = $true }

    Write-Info "Running triage-pack.ps1"
    & $scriptPath @params
}

function Run-IocScan {
    $scriptPath = Join-Path (Get-ScriptsDir) "triage-plus-ioc.ps1"
    if (!(Test-Path $scriptPath)) { throw "Missing script: $scriptPath" }
    if (-not $CaseId) { $script:CaseId = New-CaseId }

    $supported = Get-SupportedParamsFromScript -ScriptPath $scriptPath
    $params = @{}

    if ($supported.ContainsKey("TriageScript")) { $params.TriageScript = (Join-Path (Get-ScriptsDir) "triage-pack.ps1") }
    if ($supported.ContainsKey("OutDir")) { $params.OutDir = "C:\Lab\triage" }
    if ($supported.ContainsKey("Hours")) { $params.Hours = $Hours }
    if ($supported.ContainsKey("CaseId")) { $params.CaseId = $CaseId }
    if ($Zip -and $supported.ContainsKey("Zip")) { $params.Zip = $true }
    if ($BrowserArtifacts -and $supported.ContainsKey("BrowserArtifacts")) { $params.BrowserArtifacts = $true }
    if ($IocFile -and $supported.ContainsKey("IocFile")) { $params.IocFile = $IocFile }

    Write-Info "Running triage-plus-ioc.ps1"
    & $scriptPath @params
}

function Open-LatestArtifacts {
    $latest = Get-LatestBundle
    if (-not $latest) {
        Write-Warn "No triage bundles found."
        return
    }

    Write-Info ("Opening latest bundle: {0}" -f $latest.FullName)

    $targets = @(
        "meta\highlights.txt",
        "meta\timeline.csv",
        "meta\mitre-hints.txt",
        "meta\ioc-hits.txt",
        "meta\case-notes.md"
    )

    foreach ($t in $targets) {
        Open-IfExists (Join-Path $latest.FullName $t)
    }
}

function Git-Quick {
    Push-Location $Repo
    try {
        git status
        git add README.md docs scripts sample-iocs.txt 2>$null
        if (-not $CommitMessage) {
            $script:CommitMessage = Read-Host "Commit message"
        }
        if (-not $CommitMessage) {
            Write-Warn "No commit message supplied. Aborting git commit."
            return
        }
        git commit -m $CommitMessage
        git push origin main
    } finally {
        Pop-Location
    }
}

function Show-Menu {
    while ($true) {
        Clear-Host
        Write-Host "All-in-One Lab Toolkit"
        Write-Host "1) Write / refresh repo docs"
        Write-Host "2) Create sample IOC file"
        Write-Host "3) Run triage pack"
        Write-Host "4) Run triage + IOC scan"
        Write-Host "5) Open latest artifacts"
        Write-Host "6) Git status / commit / push"
        Write-Host "0) Exit"
        $choice = Read-Host "Select"

        switch ($choice) {
            "1" { Write-Docs; Pause }
            "2" { Write-SampleIocs; Pause }
            "3" { $script:CaseId = ""; Run-Triage; Pause }
            "4" {
                if (-not $IocFile) {
                    $defaultIoc = Join-Path $Repo "sample-iocs.txt"
                    if (Test-Path $defaultIoc) { $script:IocFile = $defaultIoc }
                }
                $script:CaseId = ""
                $script:Zip = $true
                $script:BrowserArtifacts = $true
                Run-IocScan
                Pause
            }
            "5" { Open-LatestArtifacts; Pause }
            "6" { Git-Quick; Pause }
            "0" { break }
            default { Pause }
        }
    }
}

function Pause { Read-Host "Press Enter to continue" | Out-Null }

if (!(Test-Path $Repo)) { throw "Repo path not found: $Repo" }

# If no action switches provided, use menu mode
if (-not ($SetupDocs -or $CreateSampleIocs -or $RunTriage -or $RunIoc -or $OpenLatest -or $GitQuick)) {
    Show-Menu
    return
}

if ($SetupDocs) { Write-Docs }
if ($CreateSampleIocs) { Write-SampleIocs }
if ($RunTriage) { Run-Triage }
if ($RunIoc) { Run-IocScan }
if ($OpenLatest) { Open-LatestArtifacts }
if ($GitQuick) { Git-Quick }


