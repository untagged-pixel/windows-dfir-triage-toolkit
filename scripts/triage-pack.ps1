<#
triage-pack.ps1
Windows Endpoint Triage Collection (Win10/11 + Server)

Usage:
  .\triage-pack.ps1
  .\triage-pack.ps1 -OutDir C:\Lab\triage -Hours 24 -Zip -CaseId IR-20260305-001
#>

[CmdletBinding()]
param(
    [string]$OutDir = "C:\Lab\triage",
    [ValidateRange(1,168)]
    [int]$Hours = 24,
    [switch]$Zip,
    [string]$CaseId = ""
)

Set-StrictMode -Version Latest
$ErrorActionPreference = "Continue"

function Write-Info([string]$msg) { Write-Host "[*] $msg" }
function Write-Warn([string]$msg) { Write-Host "[!] $msg" }

function Test-IsAdmin {
    try {
        $id = [Security.Principal.WindowsIdentity]::GetCurrent()
        $p  = New-Object Security.Principal.WindowsPrincipal($id)
        return $p.IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator)
    } catch { return $false }
}

function Ensure-Dir([string]$p) {
    if (-not (Test-Path -LiteralPath $p)) { New-Item -ItemType Directory -Path $p -Force | Out-Null }
}

function Safe-Text {
    param(
        [Parameter(Mandatory=$true)][string]$Name,
        [Parameter(Mandatory=$true)][string]$Path,
        [Parameter(Mandatory=$true)][scriptblock]$Block
    )
    try {
        & $Block | Out-File -FilePath $Path -Encoding UTF8 -Width 500 -Force
    } catch {
        ("ERROR running {0}: {1}" -f $Name, $_.Exception.Message) | Out-File -FilePath $Path -Encoding UTF8 -Force
    }
}

$hostName = $env:COMPUTERNAME
$stamp = Get-Date -Format "yyyyMMdd_HHmmss"

if ([string]::IsNullOrWhiteSpace($CaseId)) {
    $root = Join-Path $OutDir ("{0}_{1}" -f $hostName, $stamp)
} else {
    $root = Join-Path $OutDir ("{0}_{1}_{2}" -f $CaseId, $hostName, $stamp)
}

$metaDir = Join-Path $root "meta"
$sysDir  = Join-Path $root "system"
$netDir  = Join-Path $root "network"
$evtDir  = Join-Path $root "events"
$persDir = Join-Path $root "persistence"
$procDir = Join-Path $root "processes"
$swDir   = Join-Path $root "software"

Ensure-Dir $root
Ensure-Dir $metaDir
Ensure-Dir $sysDir
Ensure-Dir $netDir
Ensure-Dir $evtDir
Ensure-Dir $persDir
Ensure-Dir $procDir
Ensure-Dir $swDir

$isAdmin = Test-IsAdmin
$since = (Get-Date).AddHours(-1 * $Hours)

Write-Info "Output: $root"
Write-Info ("Lookback: last {0} hours (since {1})" -f $Hours, $since.ToString("s"))
if (-not $isAdmin) { Write-Warn "Not running as Administrator. Some data may be incomplete." }

@"
Triage Pack
CaseId: $CaseId
Host: $hostName
User: $env:USERNAME
Domain: $env:USERDOMAIN
Started: $(Get-Date -Format s)
Admin: $isAdmin
LookbackHours: $Hours
Since: $($since.ToString("s"))
"@ | Out-File (Join-Path $metaDir "run-info.txt") -Encoding UTF8 -Force

# Case notes template
$caseNotes = Join-Path $metaDir "case-notes.md"
if (!(Test-Path $caseNotes)) {
@"
# Case Notes

Case ID: $CaseId
Host: $hostName
Collected: $(Get-Date -Format s)
Lookback: last $Hours hours (since $($since.ToString("s")))

## Reported Symptom / Alert
- 

## Initial Hypothesis
- 

## Triage Actions Performed
- Ran triage-pack.ps1 and collected evidence bundle

## High-Signal Findings
From meta\highlights.txt:
- 

## Timeline
- 

## Scope / Impact
- 

## Containment / Mitigation Actions
- 

## Escalation Decision
- [ ] Escalate
- [ ] Close as benign
- [ ] Needs more data

## Evidence
- Bundle path: $root
- ZIP (if created): $($root + ".zip")
"@ | Set-Content -Path $caseNotes -Encoding UTF8
}

# System identity and OS info
Safe-Text "systeminfo" (Join-Path $sysDir "systeminfo.txt") { systeminfo }
Safe-Text "Get-ComputerInfo" (Join-Path $sysDir "computerinfo.txt") { Get-ComputerInfo | Format-List * }

# Disk / updates
Safe-Text "Volumes" (Join-Path $sysDir "volumes.txt") { Get-Volume | Sort-Object DriveLetter | Format-Table -AutoSize }
Safe-Text "PhysicalDisks" (Join-Path $sysDir "physicaldisks.txt") { if (Get-Command Get-PhysicalDisk -ErrorAction SilentlyContinue) { Get-PhysicalDisk | Format-Table -AutoSize } else { "Get-PhysicalDisk not available." } }
Safe-Text "Hotfixes" (Join-Path $sysDir "hotfixes.txt") { Get-HotFix | Sort-Object InstalledOn -Descending | Select-Object -First 50 | Format-Table -AutoSize }

# Users / groups
Safe-Text "LocalUsers" (Join-Path $sysDir "local-users.txt") { if (Get-Command Get-LocalUser -ErrorAction SilentlyContinue) { Get-LocalUser | Sort-Object Name | Format-Table -AutoSize } else { "Get-LocalUser not available." } }
Safe-Text "LocalGroups" (Join-Path $sysDir "local-groups.txt") { if (Get-Command Get-LocalGroup -ErrorAction SilentlyContinue) { Get-LocalGroup | Sort-Object Name | Format-Table -AutoSize } else { "Get-LocalGroup not available." } }
Safe-Text "WhoAmI" (Join-Path $sysDir "whoami_all.txt") { whoami /all }

# Processes
try {
    Get-Process | Sort-Object ProcessName |
        Select-Object Name,Id,CPU,StartTime,Path,Company,ProductVersion |
        Export-Csv -NoTypeInformation -Encoding UTF8 -Path (Join-Path $procDir "processes.csv") -Force
} catch { }

# DFIR process info: parent PID + hash + signature
$cim = @()
try {
    $cim = Get-CimInstance Win32_Process | Select-Object ProcessId, ParentProcessId, Name, ExecutablePath, CommandLine
} catch { }

try {
    $out = Join-Path $procDir "process-binaries.csv"
    $rows = foreach ($p in $cim) {
        $pathExe = $p.ExecutablePath
        $hash = $null
        $sig  = $null
        if ($pathExe -and (Test-Path -LiteralPath $pathExe)) {
            try { $hash = (Get-FileHash -Algorithm SHA256 -LiteralPath $pathExe -ErrorAction Stop).Hash } catch { }
            try { $sig  = (Get-AuthenticodeSignature -LiteralPath $pathExe -ErrorAction Stop).Status } catch { }
        }
        [pscustomobject]@{
            ProcessId        = $p.ProcessId
            ParentProcessId  = $p.ParentProcessId
            Name             = $p.Name
            ExecutablePath   = $pathExe
            SignatureStatus  = $sig
            SHA256           = $hash
            CommandLine      = $p.CommandLine
        }
    }
    $rows | Export-Csv -NoTypeInformation -Encoding UTF8 -Path $out -Force
} catch { }

# Suspicious PowerShell flags
try {
    $out = Join-Path $procDir "powershell-suspicious.csv"
    $hits = $cim | Where-Object {
        ($_.Name -match '^(powershell|pwsh)\.exe$') -and
        ($_.CommandLine -match '(-enc\b|/enc\b|-encodedcommand\b|-nop\b|-noprofile\b|-w\b\s*hidden|-windowstyle\b\s*hidden|-executionpolicy\b\s*bypass)')
    } | Select-Object ProcessId, ParentProcessId, Name, ExecutablePath, CommandLine

    $hits | Export-Csv -NoTypeInformation -Encoding UTF8 -Path $out -Force
} catch { }

# Services (quiet)
try {
    Get-Service -ErrorAction SilentlyContinue | Sort-Object Status,Name |
        Select-Object Status,Name,DisplayName,StartType |
        Export-Csv -NoTypeInformation -Encoding UTF8 -Path (Join-Path $procDir "services.csv") -Force
} catch { }

# Scheduled tasks
Safe-Text "ScheduledTasks" (Join-Path $persDir "scheduled-tasks.txt") {
    if (Get-Command Get-ScheduledTask -ErrorAction SilentlyContinue) {
        Get-ScheduledTask | Sort-Object TaskPath,TaskName | Select-Object TaskPath,TaskName,State,Author,Description | Format-Table -AutoSize
    } else { "Get-ScheduledTask not available." }
}

# Run keys
$runKeyPaths = @(
    "HKLM:\Software\Microsoft\Windows\CurrentVersion\Run",
    "HKLM:\Software\Microsoft\Windows\CurrentVersion\RunOnce",
    "HKCU:\Software\Microsoft\Windows\CurrentVersion\Run",
    "HKCU:\Software\Microsoft\Windows\CurrentVersion\RunOnce"
)
Safe-Text "RunKeys" (Join-Path $persDir "run-keys.txt") {
    foreach ($kp in $runKeyPaths) {
        "=== $kp ==="
        if (Test-Path $kp) { Get-ItemProperty $kp | Format-List * } else { "(missing)" }
        ""
    }
}

# Persistence heuristics
try {
    $out = Join-Path $persDir "persistence-suspicious.txt"
    "Suspicious persistence hints" | Out-File $out -Encoding UTF8 -Force
    "" | Out-File $out -Append

    $patterns = @(
        'AppData\\Roaming',
        'AppData\\Local\\Temp',
        '\\Windows\\Temp',
        '\\Users\\Public\\',
        '\.ps1\b',
        '\.vbs\b',
        '\.js\b',
        '\.hta\b',
        '\.scr\b',
        'powershell(\.exe)?\b.*(-enc\b|-encodedcommand\b|-nop\b|-w\b\s*hidden|-executionpolicy\b\s*bypass)',
        'rundll32\b',
        'regsvr32\b',
        'mshta\b',
        'wscript\b|cscript\b'
    )

    $rk = Get-Content (Join-Path $persDir "run-keys.txt") -ErrorAction SilentlyContinue
    $st = Get-Content (Join-Path $persDir "scheduled-tasks.txt") -ErrorAction SilentlyContinue
    $all = @($rk + $st) -join "`n"

    foreach ($pat in $patterns) {
        $m = [regex]::Matches($all,$pat,'IgnoreCase')
        if ($m.Count -gt 0) {
            ("Pattern: {0}  Hits: {1}" -f $pat,$m.Count) | Out-File $out -Append
        }
    }
} catch { }

# Network
Safe-Text "IPConfigAll" (Join-Path $netDir "ipconfig_all.txt") { ipconfig /all }
Safe-Text "Routes" (Join-Path $netDir "route_print.txt") { route print }
Safe-Text "ARP" (Join-Path $netDir "arp.txt") { arp -a }
Safe-Text "DNSCache" (Join-Path $netDir "dns_cache.txt") { ipconfig /displaydns }
Safe-Text "Netstat" (Join-Path $netDir "netstat_abno.txt") { netstat -abno }

try {
    if (Get-Command Get-NetTCPConnection -ErrorAction SilentlyContinue) {
        Get-NetTCPConnection |
            Select-Object LocalAddress,LocalPort,RemoteAddress,RemotePort,State,OwningProcess |
            Export-Csv -NoTypeInformation -Encoding UTF8 -Path (Join-Path $netDir "net-tcpconnections.csv") -Force
    }
} catch { }

Safe-Text "FirewallProfiles" (Join-Path $netDir "firewall_profiles.txt") {
    if (Get-Command Get-NetFirewallProfile -ErrorAction SilentlyContinue) { Get-NetFirewallProfile | Format-List * } else { "Get-NetFirewallProfile not available." }
}

# Installed programs
Safe-Text "InstalledPrograms" (Join-Path $swDir "installed-programs.txt") {
    $paths = @(
        "HKLM:\Software\Microsoft\Windows\CurrentVersion\Uninstall\*",
        "HKLM:\Software\WOW6432Node\Microsoft\Windows\CurrentVersion\Uninstall\*",
        "HKCU:\Software\Microsoft\Windows\CurrentVersion\Uninstall\*"
    )
    $items = foreach ($p in $paths) {
        if (Test-Path $p) {
            Get-ItemProperty $p -ErrorAction SilentlyContinue |
                Where-Object { $_.DisplayName } |
                Select-Object DisplayName, DisplayVersion, Publisher, InstallDate
        }
    }
    $items | Sort-Object DisplayName | Format-Table -AutoSize
}

# Recent file activity
$watchPaths = @(
    "$env:ProgramData\Microsoft\Windows\Start Menu\Programs\Startup",
    "$env:APPDATA\Microsoft\Windows\Start Menu\Programs\Startup",
    "$env:WINDIR\Temp",
    "$env:TEMP"
)
Safe-Text "RecentFiles" (Join-Path $persDir "recent-files.txt") {
    foreach ($p in $watchPaths) {
        "=== $p ==="
        if (Test-Path $p) {
            Get-ChildItem -Path $p -Recurse -ErrorAction SilentlyContinue |
                Where-Object { $_.LastWriteTime -ge $since } |
                Sort-Object LastWriteTime -Descending |
                Select-Object FullName, Length, LastWriteTime |
                Format-Table -AutoSize
        } else { "(missing)" }
        ""
    }
}

# Highlights
$hi = Join-Path $metaDir "highlights.txt"
"Highlights (quick triage)" | Out-File $hi -Encoding UTF8 -Force
"Generated: $(Get-Date -Format s)" | Out-File $hi -Append -Encoding UTF8
"" | Out-File $hi -Append -Encoding UTF8

try {
    $psHits = (Import-Csv (Join-Path $procDir "powershell-suspicious.csv") -ErrorAction SilentlyContinue).Count
    "Suspicious PowerShell hits: $psHits" | Out-File $hi -Append -Encoding UTF8
} catch { }

try {
    if (Test-Path (Join-Path $persDir "persistence-suspicious.txt")) {
        "Persistence heuristic report: persistence\persistence-suspicious.txt" | Out-File $hi -Append -Encoding UTF8
    }
} catch { }

if (Get-Command Get-NetTCPConnection -ErrorAction SilentlyContinue) {
    "" | Out-File $hi -Append -Encoding UTF8
    "Top RemoteAddress (by connection count):" | Out-File $hi -Append -Encoding UTF8
    Get-NetTCPConnection |
        Where-Object { $_.State -in @("Established","SynSent") -and $_.RemoteAddress -notin @("0.0.0.0","::","127.0.0.1","::1") } |
        Group-Object RemoteAddress | Sort-Object Count -Descending |
        Select-Object -First 15 Count, Name |
        Format-Table -AutoSize | Out-String |
        Out-File $hi -Append -Encoding UTF8
    "" | Out-File $hi -Append -Encoding UTF8

    "Suspicious outbound candidates (uncommon ports, non-private IP):" | Out-File $hi -Append -Encoding UTF8
    $commonPorts = @(80,443,53,123,22,3389,389,636,445,139,5985,5986)

    $conns = Get-NetTCPConnection | Where-Object {
        $_.State -eq "Established" -and
        $_.RemoteAddress -notin @("127.0.0.1","::1","0.0.0.0","::") -and
        $_.RemoteAddress -notmatch '^(10\.|192\.168\.|172\.(1[6-9]|2[0-9]|3[0-1])\.)' -and
        $_.RemoteAddress -notmatch '^169\.254\.' -and
        ($commonPorts -notcontains $_.RemotePort)
    }

    if ($conns) {
        $conns |
            Select-Object LocalAddress,LocalPort,RemoteAddress,RemotePort,OwningProcess |
            Sort-Object RemotePort, RemoteAddress |
            Select-Object -First 50 |
            Format-Table -AutoSize | Out-String |
            Out-File $hi -Append -Encoding UTF8
    } else {
        "(none)" | Out-File $hi -Append -Encoding UTF8
    }
} 

"Event hits (last $Hours hours):" | Out-File $hi -Append -Encoding UTF8
foreach ($id in @(4624,4625)) {
    try {
        $c = (Get-WinEvent -FilterHashtable @{LogName="Security"; Id=$id; StartTime=$since} -ErrorAction Stop).Count
        "Security Event ID $id count: $c" | Out-File $hi -Append -Encoding UTF8
    } catch { }
}
try {
    $c = (Get-WinEvent -FilterHashtable @{LogName="System"; Id=7045; StartTime=$since} -ErrorAction Stop).Count
    "System Event ID 7045 (service install) count: $c" | Out-File $hi -Append -Encoding UTF8
} catch { }

# Event logs
$evtSummary = Join-Path $evtDir "event-summary.txt"
"Event Summary (last $Hours hours)" | Out-File $evtSummary -Encoding UTF8 -Force
"" | Out-File $evtSummary -Append -Encoding UTF8

function Export-Evtx([string]$LogName) {
    $out = Join-Path $evtDir ($LogName + ".evtx")
    try { wevtutil epl $LogName $out 2>$null } catch { }
}

foreach ($ln in @("Security","System","Application")) {
    Write-Info "Collecting events: $ln (last $Hours hours)"
    try {
        $events = Get-WinEvent -FilterHashtable @{ LogName=$ln; StartTime=$since } -ErrorAction Stop |
            Select-Object TimeCreated, Id, LevelDisplayName, ProviderName, Message

        "=== $ln ===" | Out-File $evtSummary -Append -Encoding UTF8
        $events | Select-Object -First 500 | Format-List * | Out-File $evtSummary -Append -Encoding UTF8 -Width 500
        "" | Out-File $evtSummary -Append -Encoding UTF8

        Export-Evtx $ln
    } catch {
        ("=== {0} ===`nERROR: {1}`n" -f $ln, $_.Exception.Message) | Out-File $evtSummary -Append -Encoding UTF8
    }
}

# Hash inventory
Write-Info "Hashing collected files"
try {
    $hashOut = Join-Path $metaDir "sha256.csv"
    Get-ChildItem -Path $root -Recurse -File |
        Where-Object { $_.FullName -ne $hashOut } |
        Sort-Object FullName |
        Get-FileHash -Algorithm SHA256 |
        Select-Object Path, Algorithm, Hash |
        Export-Csv -NoTypeInformation -Encoding UTF8 -Path $hashOut -Force
} catch { }

# Optional ZIP
if ($Zip) {
    Write-Info "Creating ZIP"
    try {
        $zipPath = $root + ".zip"
        if (Test-Path $zipPath) { Remove-Item $zipPath -Force }
        Compress-Archive -Path (Join-Path $root "*") -DestinationPath $zipPath -Force
        Write-Info "ZIP: $zipPath"
    } catch {
        Write-Warn ("ZIP failed: {0}" -f $_.Exception.Message)
    }
}

Write-Info "Done"
