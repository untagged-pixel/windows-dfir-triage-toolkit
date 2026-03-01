# bootstrap.ps1

param(
  [string]$Config = ".\bootstrap.config.json",
  [switch]$DryRun
)

$ErrorActionPreference = "Stop"

function Log($m) {
  $t = Get-Date -Format "yyyy-MM-dd HH:mm:ss"
  $line = "[$t] $m"
  Write-Host $line
  Add-Content $global:log $line
}

function RequireAdmin {
  $id=[Security.Principal.WindowsIdentity]::GetCurrent()
  $p=New-Object Security.Principal.WindowsPrincipal($id)
  if(-not $p.IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator)){
    throw "Run PowerShell as Administrator."
  }
}

function RegDword($p,$n,$v){
  if($DryRun){Log "DRYRUN REG $p $n=$v";return}
  if(-not(Test-Path $p)){New-Item $p -Force|Out-Null}
  New-ItemProperty $p -Name $n -PropertyType DWord -Value $v -Force|Out-Null
}

function ServiceMode($name,$mode){
  $svc=Get-Service $name -ErrorAction SilentlyContinue
  if(-not $svc){Log "SKIP service $name";return}
  if($DryRun){Log "DRYRUN svc $name -> $mode";return}
  Set-Service $name -StartupType $mode
}

function WingetInstall($id){
  if($DryRun){Log "DRYRUN winget $id";return}
  winget install --id $id --silent --accept-package-agreements --accept-source-agreements
}

RequireAdmin

$cfg = Get-Content $Config -Raw | ConvertFrom-Json
$global:log = ".\bootstrap-" + (Get-Date -Format "yyyyMMdd-HHmm") + ".log"

Log "BOOTSTRAP START"

RegDword "HKLM:\SYSTEM\CurrentControlSet\Control\Lsa" "RunAsPPL" 1
RegDword "HKLM:\SYSTEM\CurrentControlSet\Control\Lsa" "RunAsPPLBoot" 1

ServiceMode "DiagTrack" "Manual"
ServiceMode "dmwappushservice" "Manual"

if($cfg.packages.wingetIds){
  foreach($p in $cfg.packages.wingetIds){
    WingetInstall $p
  }
}

Log "BOOTSTRAP COMPLETE"
Write-Host "Log file:" $global:log
