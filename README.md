# Security Audit Evidence Distributor

> A Microsoft Power Platform solution that turns **one evidence upload** into **many correctly filed copies**, driven by an audit checklist.

Security audits (CIS, NIST CSF, ISO 27001, SOC 2...) require the same document, such as an *Information Security Policy*, to be presented as evidence for dozens of controls. This project removes the copy-and-paste: the user uploads a file once, and a flow files it into the folder of **every** checklist item the document supports.

## How it works

1. **Canvas app** - the user selects an audit framework (e.g. CIS, NIST CSF). The app shows every auditable document for that framework, read from a SharePoint list.
2. **Upload** - the user picks a document and attaches the file. It lands as an **attachment on the SharePoint list item**.
3. **Power Automate flow** - triggered by the submission, it looks up the item's `DocumentID` in an **Excel checklist** (`tblChecklist`) and finds *every row with the same ID*. A document that supports 30 NIST items has 30 rows.
4. **Distribution** - for each matching row the flow creates `/<Framework>/<Item>/` in the evidence library (the folder is named after the checklist **Item**: the framework object name such as `GV.PO-01`, or the control number such as `1.1` for CIS) and recreates the attachment there.
5. **Result** - the item shows `Distributed`, and every copy is recorded in a `DistributionLog` list.

```mermaid
flowchart LR
  U[User] --> A[Power Apps<br/>pick framework + attach file]
  A --> L[(SharePoint list<br/>AuditDocuments)]
  L -->|Status = Submitted| F[Power Automate]
  X[(Excel tblChecklist<br/>DocumentID to Items)] --> F
  F --> E[(AuditEvidence library<br/>Framework / Item / files)]
  F --> G[(DistributionLog)]
```

## Example

`tblChecklist` (excerpt):

| DocumentID | Framework | Item | ItemDescription |
|---|---|---|---|
| CIS-D07 | CIS | 17.1 | Designate Personnel to Manage Incident Handling |
| CIS-D07 | CIS | 17.2 | Establish and Maintain Contact Information for Reporting Security Incidents |
| CIS-D07 | CIS | 17.4 | Establish and Maintain an Incident Response Process |

Uploading `IR-Plan.pdf` to **CIS-D07** produces:

```
AuditEvidence/CIS/17.1/2026-Q4_CIS-D07_20261207-103000_IR-Plan.pdf
AuditEvidence/CIS/17.2/2026-Q4_CIS-D07_20261207-103000_IR-Plan.pdf
AuditEvidence/CIS/17.4/2026-Q4_CIS-D07_20261207-103000_IR-Plan.pdf
```

## Features

- Framework-agnostic: add any framework by adding catalog rows and checklist rows (no code change).
- Many-to-many mapping maintained in Excel by compliance staff.
- Status tracking visible in the app (`Submitted`, `Processing`, `Distributed`, `NoMapping`, `Error`).
- Full audit trail: `DistributionLog`, SharePoint versioning, flow run history.
- Folder-name sanitization, try/catch error handling, race-condition-free submit.
- Standard connectors only (SharePoint, Excel Online (Business)): no premium licence required.

## Repository structure

```
.
├── README.md
├── data/
│   ├── catalog-sample.csv        # sample AuditDocuments rows (CIS, NIST CSF)
│   ├── checklist-sample.csv      # sample document -> item mapping
│   └── AuditChecklist.xlsx       # generated workbook with table tblChecklist
├── scripts/
│   └── generate_checklist_xlsx.py
├── sharepoint/
│   └── Provision-SharePoint.ps1  # lists, libraries, columns, seed data
├── powerapps/
│   ├── App.OnStart.fx
│   ├── scrFramework.fx
│   ├── scrDocuments.fx
│   └── scrUpload.fx
├── flows/
│   └── expressions.txt           # copy-paste expressions
└── docs/
    ├── architecture.md
    ├── data-model.md
    ├── setup-guide.md
    ├── flow-spec.md
    ├── powerapps-spec.md
    ├── testing.md
    └── troubleshooting.md
```

## Quick start

```powershell
./sharepoint/Provision-SharePoint.ps1 -SiteUrl "https://<tenant>.sharepoint.com/sites/SecurityAudit" -SeedSampleData
```
Then build the flow ([docs/flow-spec.md](docs/flow-spec.md)) and the app ([docs/powerapps-spec.md](docs/powerapps-spec.md)). Full walkthrough: [docs/setup-guide.md](docs/setup-guide.md).

## Documentation

| Document | Content |
|---|---|
| [Architecture](docs/architecture.md) | Sequence diagram, design rationale, security notes |
| [Data model](docs/data-model.md) | Lists, columns, Excel schema, status lifecycle |
| [Setup guide](docs/setup-guide.md) | End-to-end installation |
| [Flow spec](docs/flow-spec.md) | Every action, setting and expression |
| [Power Apps spec](docs/powerapps-spec.md) | Screens, Power Fx, permissions |
| [Test plan](docs/testing.md) | 11 test scenarios |
| [Troubleshooting](docs/troubleshooting.md) | Common errors and fixes |

## Important notes

- The CIS and NIST mappings in the sample data are **illustrative**; validate them against your audit scope.
- Flow and canvas app are documented as build specifications (exact actions, expressions and Power Fx). After building, export them as a Solution and commit the unpacked result to a `/solution` folder.

## License

MIT - see [LICENSE](LICENSE).
