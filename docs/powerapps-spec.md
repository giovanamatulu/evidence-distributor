# Power Apps (Canvas) Specification

Canvas apps cannot be authored from text alone, so this repository provides the **exact Power Fx** for every screen under [`/powerapps`](../powerapps) and the build instructions below. Build time: about 30 minutes.

## 1. Create the app

1. [make.powerapps.com](https://make.powerapps.com) > **Create** > **Blank canvas app** > Tablet or Phone layout.
2. Name it `Audit Evidence Uploader`.
3. **Data** > **Add data** > SharePoint > select your site > tick **`AuditDocuments`** only. (The app never touches the library or the log.)

## 2. Screens

| Screen | Purpose | Code |
|---|---|---|
| `scrFramework` | User picks the framework (CIS, NIST CSF...) and confirms the audit cycle | [`scrFramework.fx`](../powerapps/scrFramework.fx) |
| `scrDocuments` | Lists the auditable documents of that framework with status badges | [`scrDocuments.fx`](../powerapps/scrDocuments.fx) |
| `scrUpload` | Edit form with the Attachments card; submit triggers the flow | [`scrUpload.fx`](../powerapps/scrUpload.fx) |

Paste [`App.OnStart.fx`](../powerapps/App.OnStart.fx) into `App.OnStart`, then run it once (right click App > *Run OnStart*).

## 3. Build notes per screen

**scrFramework** - Add a vertical gallery `galFrameworks`, Items = `colFrameworks`. Add a text input `txtCycle`.

**scrDocuments** - Add `txtSearch`, a vertical gallery `galDocs`, and labels for title, document ID and status. Wire `OnSelect` as in the `.fx` file.

**scrUpload**
1. Insert **Edit form** `frmUpload` (DataSource `AuditDocuments`).
2. Fields: Title, DocumentID, Framework, AuditCycle, Notes, **Attachments**. Unlock the Attachments card if needed.
3. Select the Attachments control inside the card and rename it **`attEvidence`** (the Fx files depend on that name).
4. Set Title, DocumentID, Framework cards to `DisplayMode.View`.
5. Add `btnSubmit` and `btnCancel`.

## 4. Why a two-step submit?

`SubmitForm` writes the item and uploads attachments as separate calls. If `Status = "Submitted"` were written in the same step, the flow could start before the attachment exists. The `OnSuccess` Patch guarantees the file is already in place. The flow additionally verifies attachments exist (see [flow-spec](flow-spec.md), step 3).

## 5. Permissions

| Role | AuditDocuments | AuditEvidence | AuditConfig |
|---|---|---|---|
| Audit contributors (app users) | Contribute | None / Read | None |
| Audit managers | Edit | Edit | Edit |
| Flow connection owner | Edit | Contribute | Read |

Users never need access to the evidence library: the flow writes with the connection owner's identity. Use a **service account** for the connections in production.

## 6. Sharing and publishing

Save > Publish > Share with the contributors' security group. Grant the group *Contribute* on `AuditDocuments`.

## 7. Delegation

`Filter(... Framework.Value = ..., StartsWith(Title, ...))` is delegable on SharePoint, and the framework list comes from `Choices()`, so there are no delegation warnings. Keep the catalog under the list view threshold (5,000) or index `Framework` (the provisioning script already does).
