# Investigation Demo

## Simulated Scenario

A Windows endpoint triggered suspicion due to possible encoded PowerShell execution and unusual outbound traffic.

## Objective

Collect triage artifacts, review high-signal outputs, and determine whether escalation is required.

## Command Used

```powershell
.\scripts\all-in-one-lab-toolkit.ps1 -RunIoc -Zip -BrowserArtifacts -IocFile .\sample-iocs.txt
```

## Review Sequence

1. Open `meta/highlights.txt`
2. Review `meta\timeline.csv`
3. Review `meta\mitre-hints.txt`
4. Review `meta\ioc-hits.txt`
5. Document findings in `meta\case-notes.md`
