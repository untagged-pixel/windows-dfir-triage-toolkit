param(
    [string]$TriageScript = "C:\Lab\workstation-baseline\scripts\triage-pack.ps1",
    [string]$OutDir = "C:\Lab\triage",
    [int]$Hours = 24,
    [switch]$Zip,
    [string]$CaseId = "",
    [string]$IocFile = "",
    [switch]$BrowserArtifacts
)

function Write-Info($m){Write-Host "[*] $m"}

if(!$CaseId){
    $CaseId = "IR-" + (Get-Date -Format yyyyMMdd) + "-001"
}

Write-Info "CaseId: $CaseId"
Write-Info "Running triage script: $TriageScript"

$params = @{
    OutDir = $OutDir
    Hours  = $Hours
    CaseId = $CaseId
}

if($Zip){$params.Zip=$true}

& $TriageScript @params

$latest = Get-ChildItem $OutDir -Directory | Sort LastWriteTime -Descending | Select -First 1

if(!$latest){
    throw "No triage bundle found"
}

Write-Info "Latest bundle: $($latest.FullName)"

$report = Join-Path $latest.FullName "meta\ioc-hits.txt"

"IOC Scan Report" | Out-File $report -Force
"Generated: $(Get-Date)" | Out-File $report -Append

if(Test-Path $IocFile){
    "IOC file loaded: $IocFile" | Out-File $report -Append
}else{
    "No IOC file provided." | Out-File $report -Append
}

notepad $report
