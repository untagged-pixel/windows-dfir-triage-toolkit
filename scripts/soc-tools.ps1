[CmdletBinding()]
param()

Set-StrictMode -Version Latest
$ErrorActionPreference = "Continue"

$here = Split-Path -Parent $MyInvocation.MyCommand.Path

function Pause { Read-Host "Press Enter to continue" | Out-Null }

function Get-LatestTriageFolder {
    $base = "C:\Lab\triage"
    if (!(Test-Path $base)) { return $null }
    Get-ChildItem $base -Directory | Sort-Object LastWriteTime -Descending | Select-Object -First 1
}

function New-CaseId {
    param([string]$Prefix = "IR")
    $d = Get-Date -Format "yyyyMMdd"
    $base = "C:\Lab\triage"
    $n = 1
    if (Test-Path $base) {
        $existing = Get-ChildItem $base -Directory -ErrorAction SilentlyContinue |
            Where-Object { $_.Name -match "^$Prefix-$d-\d{3}_" } |
            Select-Object -ExpandProperty Name
        if ($existing) {
            $nums = $existing | ForEach-Object {
                if ($_ -match "^$Prefix-$d-(\d{3})_") { [int]$matches[1] } else { $null }
            } | Where-Object { $_ -ne $null }
            if ($nums) { $n = ($nums | Measure-Object -Maximum).Maximum + 1 }
        }
    }
    "{0}-{1}-{2:000}" -f $Prefix, $d, $n
}

while ($true) {
    Clear-Host
    Write-Host "SOC Tools"
    Write-Host "1) Site tools menu (existing)"
    Write-Host "2) Run triage (auto CaseId, 24h, Zip, BrowserArtifacts) + open notes"
    Write-Host "3) Open latest highlights"
    Write-Host "4) Open latest case notes"
    Write-Host "5) Git status (repo)"
    Write-Host "6) Git commit + push (quick)"
    Write-Host "0) Exit"
    $c = Read-Host "Select"

    switch ($c) {
        "1" {
            $st = Join-Path $here "site-tools.ps1"
            if (Test-Path $st) { & $st } else { Write-Host "Missing: $st"; Pause }
        }

        "2" {
            $case = New-CaseId
            Write-Host "[*] CaseId: $case"
            $triage = Join-Path $here "triage-pack.ps1"
            if (!(Test-Path $triage)) { Write-Host "Missing: $triage"; Pause; break }

            & $triage -Hours 24 -Zip -CaseId $case -BrowserArtifacts

            $latest = Get-LatestTriageFolder
            if ($latest) {
                $hi = Join-Path $latest.FullName "meta\highlights.txt"
                $cn = Join-Path $latest.FullName "meta\case-notes.md"
                if (Test-Path $hi) { notepad $hi }
                if (Test-Path $cn) { notepad $cn }
            }
            Pause
        }

        "3" {
            $latest = Get-LatestTriageFolder
            if ($latest) { notepad (Join-Path $latest.FullName "meta\highlights.txt") } else { Write-Host "No triage bundles found in C:\Lab\triage"; Pause }
        }

        "4" {
            $latest = Get-LatestTriageFolder
            if ($latest) { notepad (Join-Path $latest.FullName "meta\case-notes.md") } else { Write-Host "No triage bundles found in C:\Lab\triage"; Pause }
        }

        "5" {
            Push-Location (Split-Path -Parent $here)
            git status
            Pop-Location
            Pause
        }

        "6" {
            $msg = Read-Host "Commit message"
            if (-not $msg) { Write-Host "No message. Aborting."; Pause; break }
            Push-Location (Split-Path -Parent $here)
            git add scripts docs README.md 2>$null
            git commit -m $msg
            git push origin main
            Pop-Location
            Pause
        }

        "0" { break }
        default { Pause }
    }
}
