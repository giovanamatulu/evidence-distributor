// Screen: scrDocuments
// ---------------------------------------------------------------------------
// lblHeader.Text
gblFramework & " - auditable documents"

// icoBack.OnSelect
Navigate(scrFramework, ScreenTransition.Fade)

// txtSearch  (Text input)  HintText: "Search documents..."

// galDocs (vertical gallery)
//   Items:
SortByColumns(
    Filter(
        AuditDocuments,
        Framework.Value = gblFramework,
        StartsWith(Title, txtSearch.Text)
    ),
    "Title",
    SortOrder.Ascending
)

//   lblDocTitle.Text:
ThisItem.Title

//   lblDocId.Text:
ThisItem.DocumentID

//   lblStatus.Text:
ThisItem.Status.Value

//   lblStatus.Color:
Switch(
    ThisItem.Status.Value,
    "Distributed", RGBA(16, 124, 16, 1),
    "Submitted",   RGBA(0, 120, 212, 1),
    "Processing",  RGBA(0, 120, 212, 1),
    "NoMapping",   RGBA(202, 80, 16, 1),
    "Error",       RGBA(196, 49, 75, 1),
    RGBA(96, 94, 92, 1)
)

//   Card OnSelect:
Set(gblDoc, ThisItem);
Navigate(scrUpload, ScreenTransition.Fade)

// btnRefresh.OnSelect
Refresh(AuditDocuments)
