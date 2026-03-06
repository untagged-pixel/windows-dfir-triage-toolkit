# SOC / DFIR Triage Toolkit

PowerShell-based incident triage toolkit for Windows endpoints.

This project automates endpoint evidence collection, generates investigation-ready artifact bundles, and surfaces high-signal indicators to help analysts quickly determine whether suspicious activity requires escalation.

## At a Glance

User runs tool  
â†“  
Endpoint artifacts collected  
â†“  
Evidence bundle created  
â†“  
IOC + heuristic analysis  
â†“  
Investigation outputs generated  
â†“  
Case notes written  

## Architecture Diagram

```mermaid
flowchart TD
    A[Alert or Suspicion] --> B[triage-plus-ioc.ps1 or soc-tools.ps1]
    B --> C[triage-pack.ps1]
    C --> D[Evidence Bundle Created]

    D --> E[meta/highlights.txt]
    D --> F[meta/timeline.csv]
    D --> G[meta/mitre-hints.txt]
    D --> H[meta/intel-todo.txt]
    D --> I[meta/ioc-hits.txt]
    D --> J[meta/case-notes.md]
    D --> K[meta/sha256.csv]

    D --> L[processes/process-binaries.csv]
    D --> M[processes/powershell-suspicious.csv]
    D --> N[persistence/persistence-suspicious.txt]
    D --> O[network/net-tcpconnections.csv]
    D --> P[events/*.evtx]
    D --> Q[browser/*]

    E --> R[Analyst Review]
    F --> R
    G --> R
    H --> R
    I --> R
    J --> R
    K --> R
    L --> R
    M --> R
    N --> R
    O --> R
    P --> R
    Q --> R

    R --> S[Escalate]
    R --> T[Close as Benign]
    R --> U[Continue Investigation]
```

## Key Capabilities

- Windows endpoint artifact collection
- Evidence bundle generation with structured folders
- Suspicious PowerShell detection
- Persistence heuristics detection
- IOC scanning (IP, domain, hash, filename, text)
- Timeline generation for investigation review
- MITRE ATT&CK technique hint mapping
- Automated case notes template generation
- SHA256 evidence integrity hashing

## Core Scripts

### `scripts/triage-pack.ps1`
Primary endpoint triage collector.

Collects:

- running processes
- binary hashes and signatures
- services
- scheduled tasks
- run-key persistence
- network connections
- DNS cache
- firewall profiles
- Windows event logs
- recent filesystem activity

Creates investigation artifacts including:

```text
meta/highlights.txt
meta/timeline.csv
meta/intel-todo.txt
meta/mitre-hints.txt
meta/case-notes.md
meta/sha256.csv
```

### `scripts/triage-plus-ioc.ps1`
Wrapper script that:

1. Runs triage collection
2. Loads IOC list
3. Scans artifacts for matches

Produces:

```text
meta/ioc-hits.txt
```

Supported IOC types:

```text
ip:
domain:
hash:
filename:
text:
```

### `scripts/soc-tools.ps1`
Interactive menu launcher for the toolkit.

Provides quick access to:

- triage collection
- IOC scanning
- investigation artifacts
- Git workflow helpers

## Example Usage

Run triage collection:

```powershell
.\triage-pack.ps1 -Hours 24 -Zip -CaseId IR-20260306-001 -BrowserArtifacts
```

Run triage + IOC scanning:

```powershell
.\triage-plus-ioc.ps1 -Zip -BrowserArtifacts -IocFile C:\Lab\iocs.txt
```

## Evidence Bundle Structure

```text
C:\Lab\triage\<CaseID>_<HOST>_<TIMESTAMP>\

meta\
system\
network\
processes\
persistence\
software\
events\
browser\
```

## Investigation Workflow

1. Generate case ID
2. Run triage collection
3. Review `highlights.txt`
4. Review `timeline.csv`
5. Review `mitre-hints.txt`
6. Review `ioc-hits.txt`
7. Document findings in `case-notes.md`
8. Escalate or close investigation

## Purpose

This project simulates real SOC and DFIR triage workflows using PowerShell automation and structured artifact collection.

It demonstrates:

- incident triage automation
- PowerShell engineering
- DFIR artifact collection design
- IOC scanning workflows
- investigation documentation practices
- Git-tracked tooling development

## Documentation

- [Architecture](docs/architecture.md)
- [Investigation Demo](docs/investigation-demo.md)
