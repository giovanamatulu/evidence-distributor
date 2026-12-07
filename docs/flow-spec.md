# Power Automate Flow Specification

Flow name: **`Audit - Distribute Evidence by Checklist`**
Type: Automated cloud flow. All expressions are in [`flows/expressions.txt`](../flows/expressions.txt) for copy-paste.

## 1. Logic overview

```mermaid
flowchart TD
  A[Trigger: AuditDocuments item modified<br/>Status = Submitted] --> B[Init variables]
  B --> C[Status = Processing]
  C --> D[Get attachments]
  D -->|none| X1[Status = Error<br/>Terminate]
  D --> E[Excel: list rows in tblChecklist<br/>WHERE DocumentID = item.DocumentID]
  E -->|0 rows| X2[Status = NoMapping<br/>Terminate]
  E --> F{{For each attachment}}
  F --> G[Get attachment content]
  G --> H{{For each checklist row}}
  H --> I[Sanitize Framework and Item]
  I --> J[Ensure folders /Framework/Item]
  J --> K[Create file]
  K --> L[Write DistributionLog row]
  L --> H
  H --> M[Delete processed attachment]
  M --> F
  F --> N[Status = Distributed + count]
  F -.failure.-> Z[Catch: Status = Error + run link]
```

A document that supports 30 checklist items produces 30 rows in `tblChecklist` with the same `DocumentID`. The flow therefore creates 30 copies, one inside each item folder.

## 2. Connections and prerequisites

| Connector | Used for |
|---|---|
| SharePoint | Trigger, attachments, folders, files, list updates |
| Excel Online (Business) | Reading `tblChecklist` |
| Office 365 Outlook *(optional)* | Failure notifications |

Use a service account. The Excel file must be stored in a SharePoint/OneDrive location the connection can read, and must contain a table named **`tblChecklist`** with columns `DocumentID`, `Framework`, `Item`, `ItemDescription`.

## 3. Trigger

**SharePoint - When an item is created or modified**, Site = your site, List = `AuditDocuments`.

- **Trigger condition** (Settings > Trigger conditions):
  `@equals(triggerOutputs()?['body/Status/Value'], 'Submitted')`
- **Concurrency control**: On, degree **1** (the Excel connector does not like parallel reads/locks, and this keeps logs ordered).

Because the flow's own updates set the status to `Processing`/`Distributed`/`Error`, it can never re-trigger itself.

## 4. Actions (top level)

| # | Action | Name | Configuration |
|---|---|---|---|
| 1 | Initialize variable | `varCopied` | Integer, `0` |
| 2 | Initialize variable | `varLog` | String, empty |
| 3 | Compose | `Compose_Cycle` | sanitized AuditCycle (see expressions) |
| 4 | Compose | `Compose_Timestamp` | `formatDateTime(utcNow(),'yyyyMMdd-HHmmss')` |
| 5 | **Scope** | `Scope_Try` | contains steps below |
| 6 | **Scope** | `Scope_Catch` | Configure run after: **has failed**, **has timed out** of `Scope_Try` |

> Variables must be initialized at the top level, which is why they sit outside the scopes.

## 5. Inside `Scope_Try`

**Step 1 - `Update_item_Processing`** (SharePoint Update item): ID = trigger `ID`; Status Value = `Processing`; ProcessingLog = empty.

**Step 2 - `Get_attachments`** (SharePoint Get attachments): Site, List `AuditDocuments`, Id = trigger `ID`.

**Step 3 - `Condition_Has_attachments`**: `length(body('Get_attachments'))` is greater than `0`.
- *No*: `Update_item_Error_NoAttachment` (Status `Error`, ProcessingLog `No attachment found on the item.`) then **Terminate** with status *Cancelled*.

**Step 4 - `List_checklist_rows`** (Excel Online (Business) > List rows present in a table)
- Location: your SharePoint site. Document Library: `AuditConfig`. File: `AuditChecklist.xlsx`. Table: `tblChecklist`.
- **Filter Query**: `DocumentID eq '@{replace(triggerOutputs()?['body/DocumentID'], '''', '''''')}'`
- Settings > Pagination: On, threshold `5000`.

**Step 5 - `Condition_Has_mapping`**: `length(outputs('List_checklist_rows')?['body/value'])` is greater than `0`.
- *No*: `Update_item_NoMapping` (Status `NoMapping`, ProcessingLog `DocumentID not found in tblChecklist.`) then **Terminate** *Cancelled*.

**Step 6 - `Apply_to_each_attachment`** over `body('Get_attachments')` (Concurrency 1)

1. `Get_attachment_content` (SharePoint): Id = trigger `ID`; File Identifier = `items('Apply_to_each_attachment')?['Id']`.
2. **`Apply_to_each_row`** over `outputs('List_checklist_rows')?['body/value']` (Concurrency 1)
   1. `Condition_Item_not_empty` - *Yes* branch contains everything below; *No* branch appends `Row skipped: empty Item` to `varLog`.
   2. `Compose_Framework` - sanitized `Framework` value.
   3. `Compose_Item` - sanitized `Item` value (this is the **folder name**: control number such as `1.1` for CIS, or the object name such as `GV.PO-01` for NIST).
   4. `Compose_FolderPath` - `Framework/Item`.
   5. `Compose_FileName` - `<Cycle>_<DocumentID>_<Timestamp>_<original name>`.
   6. **`Scope_Ensure_folders`**
      - `Create_folder_Framework` (SharePoint Create new folder): List or Library `AuditEvidence`, Folder Path `Compose_Framework`.
      - `Create_folder_Item`: same library, Folder Path `Compose_FolderPath`. Configure run after: **is successful** and **has failed** (folder may already exist).
   7. `Create_file` (SharePoint): Folder Path `/AuditEvidence/@{outputs('Compose_FolderPath')}`, File Name `Compose_FileName`, File Content `body('Get_attachment_content')`. Configure run after `Scope_Ensure_folders`: **is successful** and **has failed**.
      > Note the difference: *Create new folder* takes a path **relative to the library**; *Create file* takes a path **including the library name**.
   8. `Create_DistributionLog_item` (SharePoint Create item on `DistributionLog`):

      | Column | Value |
      |---|---|
      | Title | `Compose_FileName` |
      | DocumentID | trigger `DocumentID` |
      | Framework | `items('Apply_to_each_row')?['Framework']` |
      | Item | `items('Apply_to_each_row')?['Item']` |
      | AuditCycle | `Compose_Cycle` |
      | DestinationPath | `/AuditEvidence/<FolderPath>/<FileName>` |
      | SourceItemId | trigger `ID` |
      | FlowRunId | `workflow()['run']['name']` |
   9. `Increment_varCopied`: +1.
3. `Delete_attachment` (SharePoint Delete attachment) - runs only on success of the row loop. Keeps the list as a clean "inbox"; the evidence lives in `AuditEvidence`. *Remove this action if you prefer to keep the attachment on the list item.*

**Step 7 - `Update_item_Distributed`**: Status `Distributed`; DistributedCount `variables('varCopied')`; LastProcessedOn `utcNow()`; ProcessingLog = `Copied @{variables('varCopied')} file(s) for @{length(outputs('List_checklist_rows')?['body/value'])} checklist item(s). @{variables('varLog')}`.

## 6. `Scope_Catch`

1. `Update_item_Error` - Status `Error`; ProcessingLog = `Flow failed. Run: <run link expression>`.
2. *(optional)* Send an email / Teams message to the submitter: `triggerOutputs()?['body/Editor/Email']` with the run link.
3. **Terminate** - Status *Failed*, so the run is shown as failed in run history.

## 7. Resulting structure

```
AuditEvidence/
  CIS/
    1.1/   2026-Q4_CIS-D02_20261207-103000_Asset-Procedure.pdf
    2.1/   2026-Q4_CIS-D02_20261207-103000_Asset-Procedure.pdf
    14.1/  2026-Q4_CIS-D01_20261207-101500_InfoSec-Policy.pdf
  NIST CSF/
    GV.PO-01/  2026-Q4_NIST-D01_20261207-102200_InfoSec-Policy.pdf
```

## 8. Design decisions

- **Timestamped file names** - no overwrite conflicts and full evidence history; re-uploads create a new file instead of failing.
- **Folder name sanitization** - SharePoint forbids `" * : < > ? / \ | # %`; all are replaced by `-`. If the expression editor rejects `'\'`, type it as `'\\'`.
- **Concurrency 1** - avoids Excel locking and interleaved logs. Throughput is roughly one file copy per 2-4 seconds.
- **Text-formatted `Item` column** - Excel would turn `1.10` into `1.1`. The checklist must keep `Item` as Text.
- **DistributionLog** - per-file audit trail (who/what/where/when) for the auditors.

## 9. Limits to be aware of

| Limit | Impact |
|---|---|
| Excel connector response: 256 MB file, 5,000 rows by default | Enable pagination (threshold 5000) for larger checklists |
| SharePoint attachment size: 250 MB | Large evidence should be uploaded straight to the library |
| SharePoint path length: 400 characters | Keep item names and file names short |
| Power Automate actions per run: depends on license | 30 items x 5 attachments = 150 file copies and about 600 actions; check your plan limits |
