#requires -Version 5.1
<#
.SYNOPSIS
Replay a paginated feed of anonymous counts or accept a caller-owned adapter.
.DESCRIPTION
No default network connection. Each page must contain disjoint counts for
one reporting window. The adapter takes a cursor and attempt number. It owns
authentication and must validate any next link before sending a request.
#>
[CmdletBinding(DefaultParameterSetName='Fixture')]
param([Parameter(ParameterSetName='Fixture')][string]$Path="$PSScriptRoot/../examples/pages.json",
      [Parameter(Mandatory,ParameterSetName='Adapter')][scriptblock]$ReadPage,
      [ValidateRange(1,10)][int]$MaxAttempts=3,[switch]$AsHtml)
$ErrorActionPreference='Stop'
$fixture=$PSCmdlet.ParameterSetName -eq 'Fixture'
if ($fixture) {
    # Windows PowerShell 5.1 can emit the whole JSON array as a single object.
    $parsed=Get-Content -Raw -LiteralPath $Path | ConvertFrom-Json
    $feed=@($parsed)
    $position=0
}
$totals=@{}
$visited=[Collections.Generic.HashSet[string]]::new([StringComparer]::Ordinal)
$cursor=''
do {
    if (!$visited.Add($cursor) -or $visited.Count -gt 1000) { throw 'Repeated cursor or page limit.' }
    for ($attempt=1; $attempt -le $MaxAttempts; $attempt++) {
        if ($fixture) {
            if ($position -ge $feed.Count) { throw 'Incomplete fixture.' }
            $page=$feed[$position++]
        } else { $page=& $ReadPage $cursor $attempt }
        if ($page.Status -eq 200) { break }
        if ($page.Status -notin 429,503 -or $attempt -eq $MaxAttempts) { throw 'Page unavailable. Discard partial totals.' }
        $delay=if ($null -ne $page.WaitSeconds) { [int]$page.WaitSeconds } else { [math]::Pow(2,$attempt) }
        if ($delay -lt 0 -or $delay -gt 120) { throw 'Defer the run to respect the retry window.' }
        if (!$fixture) { Start-Sleep -Seconds $delay }
    }
    if ($null -eq $page.Items -or $null -eq $page.Cursor) { throw 'Missing page data.' }
    foreach ($r in $page.Items) {
        if ([string]::IsNullOrWhiteSpace($r.Team) -or "$($r.Inbox)" -notmatch '^\d{1,9}$' -or
             "$($r.Sent)" -notmatch '^\d{1,9}$') { throw 'Invalid aggregate.' }
        if (!$totals.ContainsKey($r.Team)) {
            $totals[$r.Team]=[pscustomobject]@{Team=$r.Team;Inbox=[long]0;Sent=[long]0}
        }
        $totals[$r.Team].Inbox+=[long]$r.Inbox
        $totals[$r.Team].Sent+=[long]$r.Sent
    }
    $cursor=[string]$page.Cursor
} while ($cursor)
if ($fixture -and $position -ne $feed.Count) { throw 'Unused responses after the final page.' }
$rows=@($totals.Values | Sort-Object Team)
if (!$rows.Count) { throw 'Empty reporting window. Check source coverage.' }
if (!$AsHtml) { return $rows }
# Only encoded team labels and numeric counts enter the report.
$body=foreach ($row in $rows) {
    $label=[Net.WebUtility]::HtmlEncode($row.Team)
    "<tr><th scope='row'>$label</th><td>$($row.Inbox)</td><td>$($row.Sent)</td></tr>"
}
"<!doctype html><html lang='en'><meta charset='utf-8'><title>Activity by team</title><style>body{font:18px system-ui;color:#12354b;margin:3em}th,td{padding:.55em 1em;border-bottom:1px solid #c9d9e5}th{text-align:left}td{text-align:right}thead{background:#e3f4ef}</style><h1>Activity by team</h1><p>Aggregate counts for the supplied window</p><table><thead><tr><th>Team</th><th>Inbox</th><th>Sent</th></tr></thead><tbody>$($body -join '')</tbody></table></html>"
