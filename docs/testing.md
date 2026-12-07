# Test Plan

| # | Scenario | Setup | Expected result |
|---|---|---|---|
| 1 | Happy path, many items | Upload a PDF to **CIS-D07** | 3 files created: `CIS/17.1`, `CIS/17.2`, `CIS/17.4`; 3 DistributionLog rows; Status `Distributed`, DistributedCount 3 |
| 2 | Single item | Upload to **CIS-D04** | 1 file in `CIS/7.1` |
| 3 | Different framework | Upload to **NIST-D01** | 4 folders under `NIST CSF/` named `GV.PO-01`, `GV.PO-02`, `GV.RR-02`, `PR.AT-01` |
| 4 | Multiple attachments | Attach 2 files to **CIS-D01** | 2 files in each of 3 folders (6 total) |
| 5 | Unmapped document | Add a catalog entry `CIS-D99` not present in Excel | Status `NoMapping` |
| 6 | No attachment | Set Status to `Submitted` manually on an item with no file | Status `Error`, log says no attachment |
| 7 | Re-upload | Upload to **CIS-D07** a second time | New timestamped files; previous files intact |
| 8 | Special characters | Add a row with Item `A/B: "test"?` | Folder `A-B- -test--`, no failure |
| 9 | Item such as `1.10` | Add a CIS row with Item `1.10` (Text cell) | Folder named `1.10`, not `1.1` |
| 10 | Failure path | Rename the Excel table temporarily | Status `Error` and ProcessingLog contains the run link; flow shows Failed |
| 11 | Double submit | Click Submit twice quickly | Concurrency 1 serializes runs; the second run finds no attachments (already deleted) and sets Status `Error` with a clear log message, while the first run's files remain intact |

Clean up test data by deleting test folders in `AuditEvidence` and rows in `DistributionLog`.
