#!/usr/bin/env python3
"""Build AuditChecklist.xlsx (table: tblChecklist) from a CSV.

Usage:
    python scripts/generate_checklist_xlsx.py [input.csv] [output.xlsx]

Important: the Item column is written as TEXT ('@' format). Otherwise Excel
turns CIS item "1.10" into the number 1.1 and the folder name is wrong.
"""
import csv
import sys
from openpyxl import Workbook
from openpyxl.styles import Font, PatternFill, Alignment
from openpyxl.worksheet.table import Table, TableStyleInfo

src = sys.argv[1] if len(sys.argv) > 1 else "data/checklist-sample.csv"
dst = sys.argv[2] if len(sys.argv) > 2 else "data/AuditChecklist.xlsx"
HEADERS = ["DocumentID", "Framework", "Item", "ItemDescription"]

with open(src, newline="", encoding="utf-8") as f:
    rows = list(csv.DictReader(f))

wb = Workbook()
ws = wb.active
ws.title = "Checklist"
ws.append(HEADERS)
for r in rows:
    ws.append([r[h].strip() for h in HEADERS])

# Force every cell to text so identifiers are never reinterpreted.
for row in ws.iter_rows(min_row=1, max_row=ws.max_row, max_col=len(HEADERS)):
    for c in row:
        c.number_format = "@"
        c.font = Font(name="Arial", size=10)

last = ws.max_row
tab = Table(displayName="tblChecklist", ref=f"A1:D{last}")
tab.tableStyleInfo = TableStyleInfo(name="TableStyleMedium2", showRowStripes=True)
ws.add_table(tab)
for c in ws[1]:
    c.font = Font(name="Arial", size=10, bold=True, color="FFFFFF")
for col, w in zip("ABCD", (14, 14, 14, 70)):
    ws.column_dimensions[col].width = w
ws.freeze_panes = "A2"

rd = wb.create_sheet("ReadMe")
lines = [
    ("AuditChecklist - how to edit", True),
    ("One row = one (document, audit item) pair. A document that supports N items has N rows.", False),
    ("DocumentID: must match AuditDocuments.DocumentID in SharePoint exactly.", False),
    ("Framework: becomes the first-level folder in the AuditEvidence library.", False),
    ("Item: becomes the second-level folder (control number such as 1.1 for CIS, or the object name such as GV.PO-01 for NIST).", False),
    ("ItemDescription: informational only; not used by the flow.", False),
    ("Keep the Excel table named tblChecklist and keep all cells formatted as Text.", False),
    ("Sample data is illustrative only. Validate mappings against your own audit scope.", False),
]
for i, (t, b) in enumerate(lines, 1):
    cell = rd.cell(row=i, column=1, value=t)
    cell.font = Font(name="Arial", size=11 if i > 1 else 13, bold=b)
rd.column_dimensions["A"].width = 120
wb.save(dst)
print(f"Wrote {dst} with {len(rows)} rows")
