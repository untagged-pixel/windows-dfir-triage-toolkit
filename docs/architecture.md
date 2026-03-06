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
