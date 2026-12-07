# Troubleshooting

| Symptom | Likely cause | Fix |
|---|---|---|
| Flow never starts | Trigger condition false, or the app did not Patch Status | Check Status in the list; verify `Status/Value` in the trigger condition |
| Flow starts but `Get attachments` is empty | Status was set before the attachment upload | Use the two-step submit from `scrUpload.fx` |
| `NoMapping` although the row exists | DocumentID differs (spaces, case) or Excel table has a different name | Compare values exactly; confirm the table is `tblChecklist` |
| Filter Query error | Column name has spaces or special characters | Use the exact headers `DocumentID`, `Framework`, `Item` |
| Item folder `1.1` instead of `1.10` | Excel cell is numeric | Format the column as Text and retype values |
| Folder creation fails with "already exists" | Normal on re-runs | Keep run-after set to *failed* on `Create_folder_Item` and `Create_file` |
| `Create file` 404 / path not found | Path is missing the library name or has an unsanitized character | Use `/AuditEvidence/<Framework>/<Item>`; check the sanitize expression |
| Excel connector 429 / locks | Parallel runs on the same workbook | Keep concurrency 1; avoid people editing the workbook during large runs |
| Excel changes not reflected | Workbook open/cached | Wait a minute, close editing sessions |
| App shows no frameworks | `Choices()` collection empty or `OnStart` not run | Run `OnStart` manually; confirm the Framework column is a Choice type |
| Status stuck on `Processing` | Flow cancelled or timed out before Catch | Open the run history; reset Status to `Submitted` to retry |
| Attachment control missing in form | Attachments card hidden/locked | Unlock the form card and add the Attachments field |
