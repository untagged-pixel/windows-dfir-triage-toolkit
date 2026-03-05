<#
site-tools.ps1
Menu wrapper for the check-site scripts.

Assumes these scripts live in the same folder as this menu script:
- check-site.ps1 (simple True/False)
- check-site-detailed.ps1 (diagnostics)
- check-site-smart.ps1 (single target, auto https://)
- check-site-multi.ps1 (multiple targets)

Usage:
  .\site-tools.ps1
#>

$here = Split-Path -Parent $MyInvocation.MyCommand.Path

function Run-Simple {
    $u = Read-Host "Enter URL (include https:// if needed)"
    & (Join-Path $here "check-site.ps1") $u
}

function Run-Detailed {
    $u = Read-Host "Enter URL (include https:// if needed)"
    & (Join-Path $here "check-site-detailed.ps1") $u
}

function Run-SmartSingle {
    $u = Read-Host "Enter domain or URL (example.com or https://example.com)"
    & (Join-Path $here "check-site-smart.ps1") $u
}

function Run-Multi {
    $line = Read-Host "Enter one or more domains/URLs separated by spaces"
    if ([string]::IsNullOrWhiteSpace($line)) { return }
    $targets = $line -split '\s+' | Where-Object { $_ -and $_.Trim().Length -gt 0 }
    & (Join-Path $here "check-site-multi.ps1") @targets
}

function Show-Setup {
@"
Setup quick commands

1) Put scripts in one folder, example:
   C:\Lab\scripts\

2) Allow local scripts (user scope):
   Set-ExecutionPolicy -Scope CurrentUser RemoteSigned

3) Unblock a downloaded script (if needed):
   Unblock-File C:\Lab\scripts\check-site.ps1

4) Add folder to PATH (user scope), then restart terminal:
   [Environment]::SetEnvironmentVariable("PATH", $env:PATH + ";C:\Lab\scripts", "User")

5) Run by name after PATH is set (PowerShell):
   check-site example.com
"@ | Write-Host
}

while ($true) {
    Write-Host ""
    Write-Host "Site Tools Menu"
    Write-Host "1) Simple True/False (check-site.ps1)"
    Write-Host "2) Detailed diagnostics (check-site-detailed.ps1)"
    Write-Host "3) Smart single (auto https://) (check-site-smart.ps1)"
    Write-Host "4) Multi-check list (check-site-multi.ps1)"
    Write-Host "5) Show setup commands"
    Write-Host "Q) Quit"
    $choice = Read-Host "Select"

    switch ($choice.ToUpperInvariant()) {
        "1" { Run-Simple }
        "2" { Run-Detailed }
        "3" { Run-SmartSingle }
        "4" { Run-Multi }
        "5" { Show-Setup }
        "Q" { break }
        default { Write-Host "Invalid selection." }
    }
}
