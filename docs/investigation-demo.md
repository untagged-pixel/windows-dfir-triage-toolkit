# Investigation Demo

## Simulated Scenario

A Windows endpoint triggered suspicion due to possible encoded PowerShell execution and unusual outbound traffic.

## Objective

Collect triage artifacts, review high-signal outputs, and determine whether escalation is required.

## Command Used

```powershell
.\triage-plus-ioc.ps1 -Zip -BrowserArtifacts -IocFile C:\Lab\iocs.txt
```

## Expected Review Sequence

1. Open `meta/highlights.txt`
2. Check for suspicious PowerShell usage
3. Review unusual outbound connections
4. Open `meta/timeline.csv`
5. Review process start timing and related activity
6. Review `meta/mitre-hints.txt`
7. Review `meta/ioc-hits.txt`
8. Document findings in `meta/case-notes.md`

## Example Findings

- Encoded PowerShell flags detected
- External established connections identified
- Persistence heuristics triggered on suspicious startup location
- MITRE hints suggested PowerShell execution and persistence techniques

## Analyst Decision

Possible outcomes:

- escalate for deeper investigation
- classify as benign admin activity
- continue enrichment and IOC review

## Skills Demonstrated

- PowerShell automation
- evidence collection
- IOC scanning
- ATT&CK mapping
- structured investigation workflow
- incident documentation
