# Temp Cleanup Scheduled Task

## Purpose
Automates cleanup of user temp directory (%TEMP%) to prevent long-term bloat.

## What it does
- Deletes files in %TEMP% older than 7 days.
- Removes directories that become empty after file deletion.
- Skips locked/in-use items (best-effort cleanup).
- Writes a log for each run.

## Components
Installer script:
- C:\Lab\scripts\install-temp-cleanup-task.ps1

Cleanup script (executed by the task):
- C:\Lab\scripts\temp-cleanup.ps1

Logs:
- C:\Lab\logs\temp-cleanup\temp-cleanup_YYYYMMDD_HHMMSS.log

## Scheduled Task
Name:
- TempCleanup-Weekly

Schedule:
- Weekly, Sunday 09:00

Run level:
- Highest

## Verify
Task exists:
- Get-ScheduledTask -TaskName TempCleanup-Weekly

Run now:
- Start-ScheduledTask -TaskName TempCleanup-Weekly

Latest log:
- Get-ChildItem C:\Lab\logs\temp-cleanup | Sort-Object LastWriteTime -Descending | Select-Object -First 1

## Uninstall
- Unregister-ScheduledTask -TaskName TempCleanup-Weekly -Confirm:$false

(Optional) remove scripts/logs:
- Remove-Item -Force C:\Lab\scripts\install-temp-cleanup-task.ps1
- Remove-Item -Force C:\Lab\scripts\temp-cleanup.ps1
- Remove-Item -Recurse -Force C:\Lab\logs\temp-cleanup

## Common failure modes
- Task does nothing: all temp files are newer than 7 days or locked.
- Access denied: task not created/run with sufficient rights.
- Logs not created: C:\Lab path missing or permissions broken.
