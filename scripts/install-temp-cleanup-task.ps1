$DaysToKeep = 7
$TaskName   = "TempCleanup-Weekly"
$LogDir     = "C:\Lab\logs\temp-cleanup"
$ScriptDir  = "C:\Lab\scripts"
$ScriptPath = Join-Path $ScriptDir "temp-cleanup.ps1"

New-Item -ItemType Directory -Force -Path $LogDir    | Out-Null
New-Item -ItemType Directory -Force -Path $ScriptDir | Out-Null

$script = @"
param(
  [int]\$DaysToKeep = $DaysToKeep,
  [string]\$TempPath = `$env:TEMP,
  [string]\$LogDir = "$LogDir"
)

`$ErrorActionPreference = "SilentlyContinue"
`$cutoff = (Get-Date).AddDays(-`$DaysToKeep)
New-Item -ItemType Directory -Force -Path `$LogDir | Out-Null
`$log = Join-Path `$LogDir ("temp-cleanup_" + (Get-Date -Format "yyyyMMdd_HHmmss") + ".log")

"Temp cleanup run: `$(Get-Date -Format o)" | Out-File -FilePath `$log -Encoding UTF8
"Temp path: `$TempPath" | Out-File -FilePath `$log -Append -Encoding UTF8
"Cutoff: `$(`$cutoff.ToString("o")) (older than `$DaysToKeep days)" | Out-File -FilePath `$log -Append -Encoding UTF8

Get-ChildItem -LiteralPath `$TempPath -Force -Recurse -File -ErrorAction SilentlyContinue |
  Where-Object { `$_.LastWriteTime -lt `$cutoff } |
  ForEach-Object {
    try {
      `$size = `$_.Length
      `$path = `$_.FullName
      Remove-Item -LiteralPath `$path -Force -ErrorAction Stop
      "DEL FILE`t`$size`t`$path" | Out-File -FilePath `$log -Append -Encoding UTF8
    } catch {
      "SKIP FILE`t`$(`$_.Exception.Message)`t`$path" | Out-File -FilePath `$log -Append -Encoding UTF8
    }
  }

Get-ChildItem -LiteralPath `$TempPath -Force -Recurse -Directory -ErrorAction SilentlyContinue |
  Sort-Object FullName -Descending |
  ForEach-Object {
    try {
      if (-not (Get-ChildItem -LiteralPath `$_.FullName -Force -ErrorAction Stop | Select-Object -First 1)) {
        Remove-Item -LiteralPath `$_.FullName -Force -ErrorAction Stop
        "DEL DIR`t`t`$(`$_.FullName)" | Out-File -FilePath `$log -Append -Encoding UTF8
      }
    } catch {
      "SKIP DIR`t`t`$(`$_.FullName)" | Out-File -FilePath `$log -Append -Encoding UTF8
    }
  }

"Done." | Out-File -FilePath `$log -Append -Encoding UTF8
"@

Set-Content -Path $ScriptPath -Value $script -Encoding UTF8

$Action    = New-ScheduledTaskAction -Execute "PowerShell.exe" -Argument "-NoProfile -ExecutionPolicy Bypass -File `"$ScriptPath`""
$Trigger   = New-ScheduledTaskTrigger -Weekly -DaysOfWeek Sunday -At 9:00am
$Principal = New-ScheduledTaskPrincipal -UserId "$env:USERNAME" -LogonType S4U -RunLevel Highest
$Settings  = New-ScheduledTaskSettingsSet -AllowStartIfOnBatteries -DontStopIfGoingOnBatteries -StartWhenAvailable

if (Get-ScheduledTask -TaskName $TaskName -ErrorAction SilentlyContinue) {
  Unregister-ScheduledTask -TaskName $TaskName -Confirm:$false
}

Register-ScheduledTask -TaskName $TaskName -Action $Action -Trigger $Trigger -Principal $Principal -Settings $Settings | Out-Null

Write-Host "Created task: $TaskName"
Write-Host "Script: $ScriptPath"
Write-Host "Logs: $LogDir"
