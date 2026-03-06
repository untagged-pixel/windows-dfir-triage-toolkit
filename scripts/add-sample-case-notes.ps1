<#
add-sample-case-notes.ps1

Purpose:
Create docs\sample-case-notes.md in the repo and optionally commit/push it.

Usage:
  .\add-sample-case-notes.ps1
  .\add-sample-case-notes.ps1 -Repo C:\Lab\workstation-baseline
  .\add-sample-case-notes.ps1 -CommitMessage "Add sample case notes walkthrough"
#>

[CmdletBinding()]
param(
    [string]$Repo = "C:\Lab\workstation-baseline",
    [string]$CommitMessage = "Add sample case notes walkthrough"
)

Set-StrictMode -Version Latest
$ErrorActionPreference = "Stop"

if (!(Test-Path $Repo)) {
    throw "Repo path not found: $Repo"
}

$docs = Join-Path $Repo "docs"
if (!(Test-Path $docs)) {
    New-Item -ItemType Directory -Path $docs -Force | Out-Null
}

$path = Join-Path $docs "sample-case-notes.md"

$content = @'
# Sample Case Notes

## Case Metadata

- Case ID: IR-20260306-001
- Host: ADMIN
- Collection Window: Last 24 hours
- Triage Bundle: `C:\Lab\triage\IR-20260306-001_ADMIN_20260306_120000\`
- Analyst: Benjamin Huffaker

## Reported Symptom / Alert

Possible suspicious PowerShell execution and unusual outbound network connections observed during endpoint review.

## Initial Hypothesis

Potential script-based execution with outbound communications requiring verification of persistence, process lineage, and network context.

## Triage Actions Performed

- Ran `triage-pack.ps1` to collect endpoint artifacts
- Reviewed `meta\highlights.txt`
- Reviewed `meta\timeline.csv`
- Reviewed `meta\mitre-hints.txt`
- Reviewed `meta\ioc-hits.txt`
- Reviewed `processes\powershell-suspicious.csv`
- Reviewed `persistence\persistence-suspicious.txt`

## High-Signal Findings

- Suspicious PowerShell flags detected in `powershell-suspicious.csv`
- External established network connections present in `net-tcpconnections.csv`
- Persistence heuristics flagged suspicious startup-related indicators
- MITRE hints suggested possible PowerShell execution and persistence behavior
- IOC scan report created for analyst review

## Timeline Summary

- PowerShell process execution observed during review window
- Network connections established after process activity
- Related artifacts collected into structured case bundle for follow-up

## Scope / Impact

At this stage, activity appears limited to the examined endpoint. No evidence yet of confirmed lateral movement or multi-host impact. Additional validation would be required before containment.

## Containment / Mitigation Considerations

- Validate whether PowerShell activity was administrative or expected
- Confirm whether external IPs/domains are business-related
- Review parent process lineage and signed binary status
- Escalate for deeper investigation if activity cannot be explained as benign

## Escalation Decision

**Status:** Needs more data

Rationale:
Available indicators justify continued review, but current evidence alone does not confirm malicious activity.

## Evidence Reviewed

- `meta\highlights.txt`
- `meta\timeline.csv`
- `meta\mitre-hints.txt`
- `meta\ioc-hits.txt`
- `processes\process-binaries.csv`
- `processes\powershell-suspicious.csv`
- `persistence\persistence-suspicious.txt`
- `network\net-tcpconnections.csv`

## Lessons Learned

This workflow demonstrates how the toolkit supports:

- repeatable evidence collection
- high-signal triage review
- IOC matching
- MITRE ATT&CK-oriented reasoning
- structured analyst documentation
'@

Set-Content -Path $path -Value $content -Encoding UTF8
Write-Host "Created: $path"

Push-Location $Repo
try {
    git add docs\sample-case-notes.md
    git commit -m $CommitMessage
    git push origin main
    Write-Host "Committed and pushed."
}
finally {
    Pop-Location
}
