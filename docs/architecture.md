# Architecture

## Purpose

The toolkit is designed to reduce time-to-triage on a Windows endpoint by collecting high-value artifacts, surfacing fast indicators, and packaging results into a repeatable case structure.

## Workflow Diagram

```text
Alert / Suspicion
      â†“
soc-tools.ps1 or triage-plus-ioc.ps1
      â†“
triage-pack.ps1
      â†“
Evidence Bundle Created
      â†“
High-Signal Analysis Outputs
      â”œâ”€ highlights.txt
      â”œâ”€ timeline.csv
      â”œâ”€ mitre-hints.txt
      â”œâ”€ intel-todo.txt
      â””â”€ ioc-hits.txt
      â†“
case-notes.md
      â†“
Escalate / Close / Continue Investigation
```

## Evidence Generation Flow

```text
Windows Host
  â”œâ”€ Processes
  â”œâ”€ Services
  â”œâ”€ Run Keys
  â”œâ”€ Scheduled Tasks
  â”œâ”€ Network Connections
  â”œâ”€ DNS Cache
  â”œâ”€ Event Logs
  â”œâ”€ Installed Software
  â””â”€ Recent File Activity
        â†“
triage-pack.ps1
        â†“
Structured Case Folder
        â†“
Analyst Review
```

## Key Outputs

### `highlights.txt`
Fast triage summary for suspicious behavior.

### `timeline.csv`
Chronological investigation view.

### `mitre-hints.txt`
Heuristic ATT&CK technique mapping.

### `ioc-hits.txt`
Direct indicator matches against provided IOC list.

### `case-notes.md`
Analyst-facing documentation template.
