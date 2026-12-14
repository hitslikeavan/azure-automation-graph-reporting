#requires -Version 5.1
# Run only repository fixtures. No live tenant, directory or installer is needed.
[CmdletBinding()]
param()
$ErrorActionPreference='Stop'
$root = Split-Path -Parent $PSScriptRoot
foreach ($file in (Get-ChildItem -Path $root -Filter '*.ps1' -Recurse -File)) {
    $tokens=$null
    $issues=$null
    $null=[Management.Automation.Language.Parser]::ParseFile($file.FullName,[ref]$tokens,[ref]$issues)
    if ($issues.Count) { throw "$($file.Name) $issues" }
}
$expected=Get-Content "$root/examples/observed.json" -Raw | ConvertFrom-Json
$observed=@(& "$root/scripts/New-ActivityReport.ps1")
if (($observed | ConvertTo-Json -Depth 6 -Compress) -cne ($expected | ConvertTo-Json -Depth 6 -Compress)) {
    throw 'Demo output changed. Review the example and report before updating the snapshot.'
}
Import-Module Pester -ErrorAction Stop
$tests=Join-Path $PSScriptRoot 'Project.Tests.ps1'
if ((Get-Module Pester).Version.Major -ge 5) {
    $result=Invoke-Pester -Path $tests -PassThru
} else {
    $result=Invoke-Pester -Script $tests -PassThru
}
if ($result.FailedCount -or $result.PassedCount -lt 1 -or $result.Result -eq 'Failed') { throw 'Review test output.' }
"Verified $($result.PassedCount) cases and $($observed.Count) report rows."
