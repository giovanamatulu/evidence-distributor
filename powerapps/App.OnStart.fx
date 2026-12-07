// App.OnStart  -------------------------------------------------------------
// Current audit cycle, e.g. "2026-Q4"
Set(gblCycle, Text(Year(Today())) & "-Q" & Text(RoundUp(Month(Today()) / 3, 0)));

// Frameworks come straight from the Choice column definition (no delegation issues)
ClearCollect(colFrameworks, Choices(AuditDocuments.Framework));

Set(gblFramework, "");
Set(gblDoc, Blank());
