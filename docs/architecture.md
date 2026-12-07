# Architecture

```mermaid
sequenceDiagram
  actor U as Audit contributor
  participant App as Power Apps
  participant L as SharePoint list AuditDocuments
  participant F as Power Automate flow
  participant X as Excel tblChecklist
  participant E as AuditEvidence library
  participant G as DistributionLog

  U->>App: Pick framework (CIS / NIST ...)
  App->>L: Read catalog for framework
  U->>App: Select document, attach file
  App->>L: SubmitForm (attachment saved)
  App->>L: Patch Status = Submitted
  L-->>F: Item modified (trigger condition: Submitted)
  F->>L: Status = Processing, get attachments
  F->>X: Rows WHERE DocumentID = item.DocumentID
  loop each attachment x each checklist row
    F->>E: Ensure /Framework/Item, create file
    F->>G: Log copy
  end
  F->>L: Status = Distributed (count)
```

## Components

| Layer | Component | Responsibility |
|---|---|---|
| UX | Canvas app | Framework selection, document picking, attachment upload |
| Data | `AuditDocuments` | Catalog + inbox for attachments + status |
| Mapping | `AuditChecklist.xlsx` | N:M mapping of document to audit items |
| Orchestration | Cloud flow | Join on `DocumentID`, fan-out copies |
| Storage | `AuditEvidence` | Evidence organized by framework and item |
| Audit trail | `DistributionLog`, version history, flow run history | Traceability |

## Why this design

- **SharePoint list + Excel mapping** lets compliance staff maintain the mapping without touching the flow or the app. Add a row, and the next upload honors it.
- **Status-driven trigger** prevents loops and gives the app a cheap way to show progress.
- **Two-step submit** removes the attachment race condition.
- **Fan-out in the flow** (instead of shortcuts or links) puts a real copy in every item folder so auditors can hand out a folder per control without cross-references.

## Security considerations

- Use a dedicated service account and a restricted SharePoint site.
- App users need Contribute only on `AuditDocuments`; they do not see the evidence library.
- Enable versioning and retention labels on `AuditEvidence`; restrict delete to audit managers.
- Apply a DLP policy: SharePoint and Excel Online connectors in the same (business) group.
- Storage cost: fan-out duplicates files (30 items = 30 copies). If that matters, store one copy and write shortcuts/links instead (see Roadmap).

## Roadmap ideas

- Coverage dashboard (Power BI): items with at least one evidence file vs. total items.
- Evidence expiry and review dates with reminder flow.
- Approval step before distribution.
- Optional single-copy mode with link files.
