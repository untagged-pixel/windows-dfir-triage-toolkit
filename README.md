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

### `scripts/triage-plus-ioc.ps1`
Wrapper script that runs triage collection and scans the resulting bundle for IOC matches.

### `scripts/soc-tools.ps1`
Interactive menu launcher for the toolkit.

### `scripts/all-in-one-lab-toolkit.ps1`
Single entry point for setup, execution, and git workflow.

## Example Usage

```powershell
.\scripts\all-in-one-lab-toolkit.ps1 -RunTriage -Zip -BrowserArtifacts
.\scripts\all-in-one-lab-toolkit.ps1 -RunIoc -Zip -BrowserArtifacts -IocFile .\sample-iocs.txt
.\scripts\all-in-one-lab-toolkit.ps1 -SetupDocs -CreateSampleIocs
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

## Documentation

- [Architecture](docs/architecture.md)
- [Investigation Demo](docs/investigation-demo.md)
