[CmdletBinding()]
param()

Set-StrictMode -Version Latest

$here = Split-Path -Parent $MyInvocation.MyCommand.Path

function Pause { Read-Host "Press Enter to continue" | Out-Null }

function Get-LatestTriageFolder {
    $base = "C:\Lab\triage"
    if (!(Test-Path $base)) { return $null }
    Get-ChildItem $base -Directory | Sort-Object LastWriteTime -Descending | Select-Object -First 1
}

while ($true) {
    Clear-Host
    Write-Host "SOC Tools"
    Write-Host "1) Site tools menu (existing)"
    Write-Host "2) Run endpoint triage pack"
    Write-Host "3) Open latest triage highlights"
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
            $case = Read-Host "CaseId (blank ok, e.g. IR-20260305-001)"
            $zip  = Read-Host "Zip output? (y/n)"
            $args = @("-Hours","24")
            if ($zip -match '^(y|yes)$') { $args += "-Zip" }
            if ($case) { $args += @("-CaseId",$case) }

            & (Join-Path $here "triage-pack.ps1") @args
            Pause
        }
        "3" {
            $latest = Get-LatestTriageFolder
            if ($latest) {
                notepad (Join-Path $latest.FullName "meta\highlights.txt")
            } else {
                Write-Host "No triage bundles found in C:\Lab\triage"
                Pause
            }
        }
        "4" {
            $latest = Get-LatestTriageFolder
            if ($latest) {
                notepad (Join-Path $latest.FullName "meta\case-notes.md")
            } else {
                Write-Host "No triage bundles found in C:\Lab\triage"
                Pause
            }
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
