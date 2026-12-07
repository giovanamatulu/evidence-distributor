<#
.SYNOPSIS
  Provisions every SharePoint artifact required by the Security Audit Evidence Distributor.

.DESCRIPTION
  Creates:
    - List     AuditDocuments   (catalog of auditable documents; evidence arrives as attachments)
    - List     DistributionLog  (one row per file copied by the flow)
    - Library  AuditEvidence    (destination: /<Framework>/<Item>/<file>)
    - Library  AuditConfig      (holds AuditChecklist.xlsx)
  Optionally seeds the catalog and uploads the sample checklist.

.EXAMPLE
  ./Provision-SharePoint.ps1 -SiteUrl "https://contoso.sharepoint.com/sites/SecurityAudit" -SeedSampleData

.NOTES
  Requires PnP.PowerShell (Install-Module PnP.PowerShell -Scope CurrentUser)
  Run from the repository root so relative paths to /data resolve.
#>
param(
  [Parameter(Mandatory = $true)][string]$SiteUrl,
  [switch]$SeedSampleData
)

$ErrorActionPreference = "Stop"
Connect-PnPOnline -Url $SiteUrl -Interactive

function Ensure-List($title, $template) {
  if (-not (Get-PnPList -Identity $title -ErrorAction SilentlyContinue)) {
    New-PnPList -Title $title -Template $template -EnableVersioning | Out-Null
    Write-Host "Created $title" -ForegroundColor Green
  } else { Write-Host "$title already exists" -ForegroundColor Yellow }
}

function Ensure-Field($list, $xml, $name) {
  if (-not (Get-PnPField -List $list -Identity $name -ErrorAction SilentlyContinue)) {
    Add-PnPFieldFromXml -List $list -FieldXml $xml | Out-Null
    Write-Host "  + field $name"
  }
}

# ---------------------------------------------------------------- Libraries
Ensure-List "AuditEvidence" "DocumentLibrary"
Ensure-List "AuditConfig"   "DocumentLibrary"

# ---------------------------------------------------------------- AuditDocuments
Ensure-List "AuditDocuments" "GenericList"
Set-PnPList -Identity "AuditDocuments" -EnableAttachments $true | Out-Null

$frameworks = @("CIS", "NIST CSF", "NIST 800-53", "ISO 27001", "SOC 2", "PCI DSS")
$choicesXml = ($frameworks | ForEach-Object { "<CHOICE>$_</CHOICE>" }) -join ""

Ensure-Field "AuditDocuments" @"
<Field Type="Text" DisplayName="DocumentID" Name="DocumentID" StaticName="DocumentID" Required="TRUE" Indexed="TRUE" EnforceUniqueValues="TRUE" MaxLength="100" />
"@ "DocumentID"
Ensure-Field "AuditDocuments" @"
<Field Type="Choice" DisplayName="Framework" Name="Framework" StaticName="Framework" Required="TRUE" Indexed="TRUE" Format="Dropdown"><CHOICES>$choicesXml</CHOICES></Field>
"@ "Framework"
Ensure-Field "AuditDocuments" @"
<Field Type="Note" DisplayName="Description" Name="DocDescription" StaticName="DocDescription" RichText="FALSE" NumLines="4" />
"@ "DocDescription"
Ensure-Field "AuditDocuments" @"
<Field Type="Choice" DisplayName="Status" Name="Status" StaticName="Status" Required="TRUE" Indexed="TRUE" Format="Dropdown">
  <Default>NotSubmitted</Default>
  <CHOICES><CHOICE>NotSubmitted</CHOICE><CHOICE>Submitted</CHOICE><CHOICE>Processing</CHOICE><CHOICE>Distributed</CHOICE><CHOICE>NoMapping</CHOICE><CHOICE>Error</CHOICE></CHOICES>
</Field>
"@ "Status"
Ensure-Field "AuditDocuments" @"
<Field Type="Text" DisplayName="AuditCycle" Name="AuditCycle" StaticName="AuditCycle" MaxLength="50" />
"@ "AuditCycle"
Ensure-Field "AuditDocuments" @"
<Field Type="Note" DisplayName="Notes" Name="Notes" StaticName="Notes" RichText="FALSE" NumLines="4" />
"@ "Notes"
Ensure-Field "AuditDocuments" @"
<Field Type="Number" DisplayName="DistributedCount" Name="DistributedCount" StaticName="DistributedCount" Decimals="0" />
"@ "DistributedCount"
Ensure-Field "AuditDocuments" @"
<Field Type="DateTime" DisplayName="LastProcessedOn" Name="LastProcessedOn" StaticName="LastProcessedOn" Format="DateTime" />
"@ "LastProcessedOn"
Ensure-Field "AuditDocuments" @"
<Field Type="Note" DisplayName="ProcessingLog" Name="ProcessingLog" StaticName="ProcessingLog" RichText="FALSE" NumLines="8" />
"@ "ProcessingLog"

# ---------------------------------------------------------------- DistributionLog
Ensure-List "DistributionLog" "GenericList"
Ensure-Field "DistributionLog" '<Field Type="Text" DisplayName="DocumentID" Name="DocumentID" StaticName="DocumentID" Indexed="TRUE" />' "DocumentID"
Ensure-Field "DistributionLog" '<Field Type="Text" DisplayName="Framework" Name="LogFramework" StaticName="LogFramework" />' "LogFramework"
Ensure-Field "DistributionLog" '<Field Type="Text" DisplayName="Item" Name="LogItem" StaticName="LogItem" />' "LogItem"
Ensure-Field "DistributionLog" '<Field Type="Text" DisplayName="AuditCycle" Name="AuditCycle" StaticName="AuditCycle" />' "AuditCycle"
Ensure-Field "DistributionLog" '<Field Type="Note" DisplayName="DestinationPath" Name="DestinationPath" StaticName="DestinationPath" RichText="FALSE" NumLines="3" />' "DestinationPath"
Ensure-Field "DistributionLog" '<Field Type="Number" DisplayName="SourceItemId" Name="SourceItemId" StaticName="SourceItemId" Decimals="0" />' "SourceItemId"
Ensure-Field "DistributionLog" '<Field Type="Text" DisplayName="FlowRunId" Name="FlowRunId" StaticName="FlowRunId" />' "FlowRunId"

# ---------------------------------------------------------------- Seed data
if ($SeedSampleData) {
  Write-Host "Seeding sample catalog..." -ForegroundColor Cyan
  Import-Csv "./data/catalog-sample.csv" | ForEach-Object {
    Add-PnPListItem -List "AuditDocuments" -Values @{
      Title          = $_.Title
      DocumentID     = $_.DocumentID
      Framework      = $_.Framework
      DocDescription = $_.Description
      Status         = "NotSubmitted"
    } | Out-Null
  }
  Write-Host "Uploading sample checklist workbook..." -ForegroundColor Cyan
  Add-PnPFile -Path "./data/AuditChecklist.xlsx" -Folder "AuditConfig" | Out-Null
}

Write-Host "`nDone. Next: build the flow (docs/flow-spec.md) and the app (docs/powerapps-spec.md)." -ForegroundColor Green
