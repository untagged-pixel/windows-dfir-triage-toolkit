<#
fix-all-in-one-launcher.ps1

Purpose:
Patch all-in-one-lab-toolkit.ps1 so it no longer passes unsupported
-BrowserArtifacts to triage-pack.ps1 and triage-plus-ioc.ps1.

What it does:
- Creates a backup of all-in-one-lab-toolkit.ps1
- Removes lines that pass $params.BrowserArtifacts = $true
- Leaves all other logic unchanged

Usage:
  powershell -ExecutionPolicy Bypass -File .\fix-all-in-one-launcher.ps1
  powershell -ExecutionPolicy Bypass -File .\fix-all-in-one-launcher.ps1 -Path "C:\Lab\workstation-baseline\scripts\all-in-one-lab-toolkit.ps1"
#>

[CmdletBinding()]
param(
    [string]$Path = "C:\Lab\workstation-baseline\scripts\all-in-one-lab-toolkit.ps1"
)

Set-StrictMode -Version Latest
$ErrorActionPreference = "Stop"

if (!(Test-Path $Path)) {
    throw "Target file not found: $Path"
}

$raw = Get-Content $Path -Raw

# Backup first
$backup = "$Path.bak"
Set-Content -Path $backup -Value $raw -Encoding UTF8

# Remove BrowserArtifacts pass-through lines
$updated = $raw -replace '(?m)^\s*if \(\$BrowserArtifacts\) \{ \$params\.BrowserArtifacts = \$true \}\r?\n?', ''

if ($updated -eq $raw) {
    Write-Host "No BrowserArtifacts pass-through lines found. Nothing changed."
    Write-Host "Backup created: $backup"
    exit 0
}

Set-Content -Path $Path -Value $updated -Encoding UTF8

Write-Host "Patched: $Path"
Write-Host "Backup:  $backup"
Write-Host ""
Write-Host "Test with:"
Write-Host 'powershell -ExecutionPolicy Bypass -File "C:\Lab\workstation-baseline\scripts\all-in-one-lab-toolkit.ps1" -RunTriage -Zip'
