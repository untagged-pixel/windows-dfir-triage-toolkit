# triage-pack.ps1

Windows endpoint triage collection script (Windows 10/11 + Windows Server).

## Purpose

Collect first-pass host, process, network, persistence, and event-log artifacts into a timestamped evidence folder suitable for rapid incident triage and escalation notes.

## Output

Default output folder:

- `C:\Lab\triage\HOSTNAME_YYYYMMDD_HHMMSS\`

Subfolders:

- `meta\` run context and SHA256 inventory
- `system\` OS identity, disks, hotfixes, local users/groups
- `processes\` processes and services (CSV)
- `network\` IP config, routes, ARP, DNS cache, netstat, TCP connections
- `persistence\` scheduled tasks, Run keys, recent file activity in common paths
- `events\` event summary (text) + EVTX exports when possible
- `software\` installed program inventory (best-effort)

## Usage

Run with defaults (24h lookback):

```powershell
.\triage-pack.ps1
```

Specify output directory, lookback, and ZIP packaging:

```powershell
.\triage-pack.ps1 -OutDir C:\Lab\triage -Hours 24 -Zip
```

## Notes

- Running as Administrator improves fidelity, especially for Security event log access and process path details.
- EVTX exports can be large. The script always produces a capped text summary for quick scanning.
- Treat output as sensitive. It may contain usernames, hostnames, and application inventory.

## What to look for quickly

Network:

- Unexpected remote connections, repeated outbound attempts, unusual ports
- New listeners or services bound to public interfaces
- Suspicious DNS cache entries

Persistence:

- New scheduled tasks
- Unfamiliar Run key entries
- Recent files in Startup folders or Temp paths

Events (last 24h):

- Repeated logon failures
- New service installs
- Unexpected reboots, crashes, driver issues
