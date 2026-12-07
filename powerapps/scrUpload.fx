// Screen: scrUpload
// ---------------------------------------------------------------------------
// frmUpload  (Edit form)
//   DataSource:   AuditDocuments
//   Item:         LookUp(AuditDocuments, ID = gblDoc.ID)
//   DefaultMode:  FormMode.Edit
//   Visible cards (others hidden):
//     Title            -> DisplayMode.View
//     DocumentID       -> DisplayMode.View
//     Framework        -> DisplayMode.View
//     AuditCycle       -> Default: gblCycle           (editable)
//     Notes            -> editable
//     Attachments      -> rename inner control to  attEvidence
//   Hide the Status card (it is changed by the Patch in OnSuccess, never by the user).

// frmUpload.OnSuccess
// Two-step on purpose: SubmitForm uploads the attachments first; only then do we
// flip Status to "Submitted", which is what triggers the flow. This avoids the
// race condition where the flow fires before the attachment exists.
Patch(
    AuditDocuments,
    LookUp(AuditDocuments, ID = frmUpload.LastSubmit.ID),
    { Status: { Value: "Submitted" } }
);
Notify("Evidence submitted. Distribution to the checklist folders has started.", NotificationType.Success);
Refresh(AuditDocuments);
Navigate(scrDocuments, ScreenTransition.Fade)

// frmUpload.OnFailure
Notify("Upload failed: " & frmUpload.Error, NotificationType.Error)

// btnSubmit.DisplayMode
If(
    CountRows(attEvidence.Attachments) > 0,
    DisplayMode.Edit,
    DisplayMode.Disabled
)

// btnSubmit.OnSelect
SubmitForm(frmUpload)

// btnCancel.OnSelect
ResetForm(frmUpload);
Navigate(scrDocuments, ScreenTransition.Fade)
