// Screen: scrFramework  (home)
// ---------------------------------------------------------------------------
// lblTitle.Text
"Security Audit - Evidence Upload"

// txtCycle (Text input)
//   Default:   gblCycle
//   OnChange:  Set(gblCycle, Trim(txtCycle.Text))

// galFrameworks (vertical gallery, template = one button-like card)
//   Items:
colFrameworks
//   lblFrameworkName.Text:
ThisItem.Value
//   OnSelect (on the card / rectangle):
Set(gblFramework, ThisItem.Value);
Navigate(scrDocuments, ScreenTransition.Fade)

// lblCycleHint.Text
"Audit cycle: " & gblCycle
