param(
    [string]$Repo = "C:\Lab\workstation-baseline"
)

$docs = Join-Path $Repo "docs"
New-Item -ItemType Directory -Path $docs -Force | Out-Null

$readme = @"
# SOC / DFIR Triage Toolkit

PowerShell-based incident triage toolkit for Windows endpoints.

## At a Glance

User runs tool
↓
Endpoint artifacts collected
↓
Evidence bundle created
↓
IOC + heuristic analysis
↓
Investigation outputs generated
↓
Case notes written
"@

$architecture = @"
# Architecture

Alert
↓
triage-plus-ioc.ps1
↓
triage-pack.ps1
↓
Evidence Bundle
↓
highlights.txt
timeline.csv
mitre-hints.txt
ioc-hits.txt
↓
case-notes.md
"@

$demo = @"
# Investigation Demo

Example run:

.\triage-plus-ioc.ps1 -Zip -BrowserArtifacts

Review order:

1 highlights.txt
2 timeline.csv
3 mitre-hints.txt
4 ioc-hits.txt
5 case-notes.md
"@

Set-Content (Join-Path $Repo "README.md") $readme
Set-Content (Join-Path $docs "architecture.md") $architecture
Set-Content (Join-Path $docs "investigation-demo.md") $demo

Write-Host "Docs created."
