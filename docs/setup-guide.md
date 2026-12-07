# Setup Guide

Estimated time: 1 hour.

## Prerequisites
- Microsoft 365 with SharePoint Online, Power Apps and Power Automate (standard connectors only; **no premium licence needed**).
- Permission to create a site (or Owner on an existing one).
- PowerShell 7+ with `Install-Module PnP.PowerShell -Scope CurrentUser` (or create the lists manually from [data-model.md](data-model.md)).
- Python 3.9+ with `openpyxl` only if you want to regenerate the checklist workbook.

## Step 1 - Create a SharePoint site
Create a Team or Communication site, e.g. `https://contoso.sharepoint.com/sites/SecurityAudit`.

## Step 2 - Provision lists and libraries
```powershell
git clone https://github.com/<you>/security-audit-evidence-distributor.git
cd security-audit-evidence-distributor
./sharepoint/Provision-SharePoint.ps1 -SiteUrl "https://contoso.sharepoint.com/sites/SecurityAudit" -SeedSampleData
```
`-SeedSampleData` loads the sample catalog (CIS and NIST CSF) and uploads `AuditChecklist.xlsx` into `AuditConfig`. Omit it for an empty installation.

## Step 3 - Prepare your real checklist
1. Fill `data/checklist-sample.csv` (or edit the Excel directly in SharePoint). One row per (document, item).
2. Regenerate if you work from CSV: `python scripts/generate_checklist_xlsx.py data/my-checklist.csv data/AuditChecklist.xlsx`.
3. Upload it to the `AuditConfig` library. Keep the table name `tblChecklist`.
4. Add matching catalog entries to `AuditDocuments` (DocumentID, Title, Framework).

## Step 4 - Build the flow
Follow [flow-spec.md](flow-spec.md). Test with one document before turning it on for everyone.

## Step 5 - Build the app
Follow [powerapps-spec.md](powerapps-spec.md), then publish and share.

## Step 6 - Smoke test
See [testing.md](testing.md).

## Step 7 - Go live
- Move the flow and app into a **Solution** (make.powerapps.com > Solutions) so they can be exported, versioned and promoted across environments. Commit the exported unpacked solution to a `/solution` folder with `pac solution unpack`.
- Switch the flow connections to a service account.
- Set permissions per the matrix in [powerapps-spec.md](powerapps-spec.md#5-permissions).
