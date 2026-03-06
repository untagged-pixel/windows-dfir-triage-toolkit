<#
triage-plus-ioc.ps1
Runs triage-pack.ps1, then scans the resulting evidence bundle for IOC hits.

IOC file format:
- One indicator per line
- Blank lines and lines starting with # are ignored
- Supported:
  ip:1.2.3.4
  domain:example.com
  hash:<sha256>
  text:powershell -enc
  filename:evil.ps1

Examples:
  .\triage-plus-ioc.ps1
  .\triage-plus-ioc.ps1 -IocFile C:\Lab\iocs.txt
  .\triage-plus-ioc.ps1 -CaseId IR-20260306-001 -BrowserArtifacts
#>

[CmdletBinding()]
param(
    [string]$TriageScript = "",
    [string]$OutDir = "C:\Lab\triage",
    [ValidateRange(1,168)]
    [int]$Hours = 24,
    [switch]$Zip,
    [string]$CaseId = "",
    [switch]$BrowserArtifacts,
    [string]$IocFile = ""
)

Set-StrictMode -Version Latest
$ErrorActionPreference = "Stop"

function Write-Info([string]$msg) { Write-Host "[*] $msg" }
function Write-Warn([string]$msg) { Write-Host "[!] $msg" }

function New-CaseId {
    $d = Get-Date -Format "yyyyMMdd"
    $base = $OutDir
    $n = 1
    if (Test-Path $base) {
        $existing = Get-ChildItem $base -Directory -ErrorAction SilentlyContinue |
            Where-Object { $_.Name -match "^IR-$d-\d{3}_" } |
            Select-Object -ExpandProperty Name
        if ($existing) {
            $nums = $existing | ForEach-Object {
                if ($_ -match "^IR-$d-(\d{3})_") { [int]$matches[1] }
            }
            if ($nums) { $n = ($nums | Measure-Object -Maximum).Maximum + 1 }
        }
    }
    "IR-{0}-{1:000}" -f $d, $n
}

function Get-LatestBundle {
    Get-ChildItem $OutDir -Directory -ErrorAction SilentlyContinue |
        Sort-Object LastWriteTime -Descending |
        Select-Object -First 1
}

function Load-Iocs([string]$Path) {
    $ioc = [ordered]@{
        IP       = New-Object System.Collections.Generic.List[string]
        Domain   = New-Object System.Collections.Generic.List[string]
        Hash     = New-Object System.Collections.Generic.List[string]
        Text     = New-Object System.Collections.Generic.List[string]
        Filename = New-Object System.Collections.Generic.List[string]
    }

    if (-not $Path -or -not (Test-Path $Path)) { return $ioc }

    foreach ($line in Get-Content $Path -ErrorAction SilentlyContinue) {
        $s = $line.Trim()
        if (-not $s -or $s.StartsWith("#")) { continue }

        if ($s -match '^(ip|domain|hash|text|filename):(.*)$') {
            $type = $matches[1].ToLowerInvariant()
            $val  = $matches[2].Trim()
            switch ($type) {
                "ip"       { $ioc.IP.Add($val) }
                "domain"   { $ioc.Domain.Add($val.ToLowerInvariant()) }
                "hash"     { $ioc.Hash.Add($val.ToUpperInvariant()) }
                "text"     { $ioc.Text.Add($val) }
                "filename" { $ioc.Filename.Add($val.ToLowerInvariant()) }
            }
        } else {
            $ioc.Text.Add($s)
        }
    }

    $ioc
}

function Add-Hit {
    param(
        [System.Collections.Generic.List[object]]$Hits,
        [string]$Type,
        [string]$Indicator,
        [string]$Source,
        [string]$Evidence
    )
    $Hits.Add([pscustomobject]@{
        Type      = $Type
        Indicator = $Indicator
        Source    = $Source
        Evidence  = $Evidence
    })
}

function Scan-Bundle {
    param(
        [Parameter(Mandatory=$true)][string]$BundlePath,
        [Parameter(Mandatory=$true)]$Ioc
    )

    $hits = New-Object System.Collections.Generic.List[object]

    $metaDir = Join-Path $BundlePath "meta"
    $netDir  = Join-Path $BundlePath "network"
    $procDir = Join-Path $BundlePath "processes"
    $persDir = Join-Path $BundlePath "persistence"

    $netCsv = Join-Path $netDir "net-tcpconnections.csv"
    if (Test-Path $netCsv -and $Ioc.IP.Count -gt 0) {
        $rows = Import-Csv $netCsv -ErrorAction SilentlyContinue
        foreach ($ip in $Ioc.IP) {
            $m = $rows | Where-Object { $_.RemoteAddress -eq $ip -or $_.LocalAddress -eq $ip }
            foreach ($row in $m) {
                Add-Hit $hits "IP" $ip "network\net-tcpconnections.csv" ("{0}:{1} -> {2}:{3} State={4} PID={5}" -f $row.LocalAddress,$row.LocalPort,$row.RemoteAddress,$row.RemotePort,$row.State,$row.OwningProcess)
            }
        }
    }

    $dnsTxt = Join-Path $netDir "dns_cache.txt"
    if (Test-Path $dnsTxt -and $Ioc.Domain.Count -gt 0) {
        $raw = Get-Content $dnsTxt -Raw -ErrorAction SilentlyContinue
        foreach ($d in $Ioc.Domain) {
            if ($raw -match [regex]::Escape($d)) {
                Add-Hit $hits "Domain" $d "network\dns_cache.txt" "Domain found in DNS cache output"
            }
        }
    }

    $procCsv = Join-Path $procDir "process-binaries.csv"
    if (Test-Path $procCsv -and $Ioc.Hash.Count -gt 0) {
        $rows = Import-Csv $procCsv -ErrorAction SilentlyContinue
        foreach ($h in $Ioc.Hash) {
            $m = $rows | Where-Object { $_.SHA256 -and $_.SHA256.ToUpperInvariant() -eq $h }
            foreach ($row in $m) {
                Add-Hit $hits "Hash" $h "processes\process-binaries.csv" ("PID={0} Name={1} Path={2}" -f $row.ProcessId,$row.Name,$row.ExecutablePath)
            }
        }
    }

    if ($Ioc.Filename.Count -gt 0) {
        $files = Get-ChildItem $BundlePath -Recurse -File -ErrorAction SilentlyContinue
        foreach ($fn in $Ioc.Filename) {
            $m = $files | Where-Object { $_.Name.ToLowerInvariant() -eq $fn }
            foreach ($f in $m) {
                Add-Hit $hits "Filename" $fn $f.FullName.Replace($BundlePath + "\", "") "Filename matched"
            }
        }
    }

    $textTargets = @(
        (Join-Path $metaDir "highlights.txt"),
        (Join-Path $metaDir "timeline.csv"),
        (Join-Path $metaDir "intel-todo.txt"),
        (Join-Path $metaDir "mitre-hints.txt"),
        (Join-Path $persDir "persistence-suspicious.txt"),
        (Join-Path $procDir "powershell-suspicious.csv"),
        (Join-Path $procDir "process-binaries.csv")
    ) | Where-Object { Test-Path $_ }

    if ($Ioc.Text.Count -gt 0) {
        foreach ($target in $textTargets) {
            $raw = Get-Content $target -Raw -ErrorAction SilentlyContinue
            foreach ($needle in $Ioc.Text) {
                if ($raw -match [regex]::Escape($needle)) {
                    Add-Hit $hits "Text" $needle ($target.Replace($BundlePath + "\", "")) "Literal text match"
                }
            }
        }
    }

    $hits
}

$here = Split-Path -Parent $MyInvocation.MyCommand.Path
if (-not $TriageScript) {
    $TriageScript = Join-Path $here "triage-pack.ps1"
}
if (-not (Test-Path $TriageScript)) {
    throw "triage-pack.ps1 not found: $TriageScript"
}

if (-not $CaseId) {
    $CaseId = New-CaseId
}

Write-Info ("CaseId: {0}" -f $CaseId)
Write-Info ("Running triage script: {0}" -f $TriageScript)

$triageParams = @{
    OutDir = $OutDir
    Hours  = $Hours
    CaseId = $CaseId
}

if ($Zip) { $triageParams.Zip = $true }
if ($BrowserArtifacts) { $triageParams.BrowserArtifacts = $true }

& $TriageScript @triageParams

$latest = Get-LatestBundle
if (-not $latest) {
    throw "No triage bundle found in $OutDir"
}

Write-Info ("Latest bundle: {0}" -f $latest.FullName)

$ioc = Load-Iocs $IocFile
$hits = Scan-Bundle -BundlePath $latest.FullName -Ioc $ioc

$metaDir = Join-Path $latest.FullName "meta"
$report  = Join-Path $metaDir "ioc-hits.txt"

"IOC Scan Report" | Out-File $report -Encoding UTF8 -Force
"Generated: $(Get-Date -Format s)" | Out-File $report -Append -Encoding UTF8
"Bundle: $($latest.FullName)" | Out-File $report -Append -Encoding UTF8
"IOC File: $IocFile" | Out-File $report -Append -Encoding UTF8
"" | Out-File $report -Append -Encoding UTF8

if ($IocFile -and (Test-Path $IocFile)) {
    "Loaded indicators:" | Out-File $report -Append -Encoding UTF8
    "IP:       $($ioc.IP.Count)" | Out-File $report -Append -Encoding UTF8
    "Domain:   $($ioc.Domain.Count)" | Out-File $report -Append -Encoding UTF8
    "Hash:     $($ioc.Hash.Count)" | Out-File $report -Append -Encoding UTF8
    "Text:     $($ioc.Text.Count)" | Out-File $report -Append -Encoding UTF8
    "Filename: $($ioc.Filename.Count)" | Out-File $report -Append -Encoding UTF8
    "" | Out-File $report -Append -Encoding UTF8
} else {
    "No IOC file provided. Report will show zero user-defined hits." | Out-File $report -Append -Encoding UTF8
    "" | Out-File $report -Append -Encoding UTF8
}

if ($hits.Count -gt 0) {
    $hits | Format-Table -AutoSize Type,Indicator,Source,Evidence | Out-String |
        Out-File $report -Append -Encoding UTF8
} else {
    "(no IOC hits)" | Out-File $report -Append -Encoding UTF8
}

Write-Info ("IOC report: {0}" -f $report)

$highlights = Join-Path $metaDir "highlights.txt"
if (Test-Path $highlights) {
    Add-Content -Path $highlights -Value ""
    Add-Content -Path $highlights -Value "IOC report: meta\ioc-hits.txt"
}

notepad $report

