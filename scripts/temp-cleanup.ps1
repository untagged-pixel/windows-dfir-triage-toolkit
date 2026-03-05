param(
  [int]\7 = 7,
  [string]\ = $env:TEMP,
  [string]\C:\Lab\logs\temp-cleanup = "C:\Lab\logs\temp-cleanup"
)

$ErrorActionPreference = "SilentlyContinue"
$cutoff = (Get-Date).AddDays(-$DaysToKeep)
New-Item -ItemType Directory -Force -Path $LogDir | Out-Null
$log = Join-Path $LogDir ("temp-cleanup_" + (Get-Date -Format "yyyyMMdd_HHmmss") + ".log")

"Temp cleanup run: $(Get-Date -Format o)" | Out-File -FilePath $log -Encoding UTF8
"Temp path: $TempPath" | Out-File -FilePath $log -Append -Encoding UTF8
"Cutoff: $($cutoff.ToString("o")) (older than $DaysToKeep days)" | Out-File -FilePath $log -Append -Encoding UTF8

Get-ChildItem -LiteralPath $TempPath -Force -Recurse -File -ErrorAction SilentlyContinue |
  Where-Object { $_.LastWriteTime -lt $cutoff } |
  ForEach-Object {
    try {
      $size = $_.Length
      $path = $_.FullName
      Remove-Item -LiteralPath $path -Force -ErrorAction Stop
      "DEL FILE	$size	$path" | Out-File -FilePath $log -Append -Encoding UTF8
    } catch {
      "SKIP FILE	$($_.Exception.Message)	$path" | Out-File -FilePath $log -Append -Encoding UTF8
    }
  }

Get-ChildItem -LiteralPath $TempPath -Force -Recurse -Directory -ErrorAction SilentlyContinue |
  Sort-Object FullName -Descending |
  ForEach-Object {
    try {
      if (-not (Get-ChildItem -LiteralPath $_.FullName -Force -ErrorAction Stop | Select-Object -First 1)) {
        Remove-Item -LiteralPath $_.FullName -Force -ErrorAction Stop
        "DEL DIR		$($_.FullName)" | Out-File -FilePath $log -Append -Encoding UTF8
      }
    } catch {
      "SKIP DIR		$($_.FullName)" | Out-File -FilePath $log -Append -Encoding UTF8
    }
  }

"Done." | Out-File -FilePath $log -Append -Encoding UTF8
