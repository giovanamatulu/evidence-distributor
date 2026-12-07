# Data Model

## AuditDocuments (SharePoint list, attachments enabled)

The catalog of auditable documents. **This is the list the Canvas app reads and the one that receives the attachments.**

| Column | Type | Notes |
|---|---|---|
| Title | Single line | Document name, e.g. *Information Security Policy* |
| **DocumentID** | Single line, required, **unique**, indexed | The join key shared with Excel, e.g. `CIS-D01` |
| **Framework** | Choice, required, indexed | `CIS`, `NIST CSF`, `NIST 800-53`, `ISO 27001`, `SOC 2`, `PCI DSS` (edit to taste) |
| Description | Multiline plain | Guidance shown to uploaders |
| **Status** | Choice | `NotSubmitted` (default), `Submitted`, `Processing`, `Distributed`, `NoMapping`, `Error` |
| AuditCycle | Single line | e.g. `2026-Q4`, set by the app |
| Notes | Multiline plain | Free text from uploader |
| DistributedCount | Number | Files created in the last run |
| LastProcessedOn | Date/time | Set by the flow |
| ProcessingLog | Multiline plain | Result or error text with run link |

### Status lifecycle

```
NotSubmitted -> Submitted (app) -> Processing (flow) -> Distributed
                                                     -> NoMapping  (DocumentID absent from Excel)
                                                     -> Error      (any failure; see ProcessingLog)
```

## AuditChecklist.xlsx (table `tblChecklist`, in library `AuditConfig`)

| Column | Meaning |
|---|---|
| **DocumentID** | Matches `AuditDocuments.DocumentID`. Repeats once per audit item the document supports |
| Framework | First-level destination folder |
| **Item** | Second-level destination folder: framework object name (`GV.PO-01`) or control number (`1.1`) |
| ItemDescription | Informational only |

Example: the *Incident Response Plan* (`CIS-D07`) has three rows (17.1, 17.2, 17.4), so it is copied into three folders.

Rules:
- Keep all cells **Text** (the generator script does this). `1.10` must not become `1.1`.
- Keep the table name `tblChecklist` and the column headers unchanged.
- No merged cells, no blank rows inside the table.
- One DocumentID can map to rows of several frameworks; the row's own `Framework` drives the folder.

## AuditEvidence (document library)

Written exclusively by the flow: `/<Framework>/<Item>/<Cycle>_<DocumentID>_<timestamp>_<original file name>`.
Recommended: enable versioning, and apply a retention label per your audit policy.

## DistributionLog (SharePoint list)

One row per file created: Title (file name), DocumentID, Framework, Item, AuditCycle, DestinationPath, SourceItemId, FlowRunId. Use it for auditor questions such as "where did this policy end up?".

## Entity relationship

```mermaid
erDiagram
  AuditDocuments ||--o{ tblChecklist : "DocumentID"
  tblChecklist ||--o{ AuditEvidence : "Framework/Item folder"
  AuditDocuments ||--o{ DistributionLog : "DocumentID"
```
