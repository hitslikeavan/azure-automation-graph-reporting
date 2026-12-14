#requires -Version 5.1
<#
.SYNOPSIS
Read a synthetic report by default. Optional live mode uses an existing,
authorized Microsoft Graph Reports session to obtain aggregate counts only.
.DESCRIPTION
This is a separate operational summary. Send/receive activity and folder
inventory have different semantics and should not be merged.
#>
[CmdletBinding(DefaultParameterSetName='Offline',SupportsShouldProcess)]
param([Parameter(ParameterSetName='Offline')][string]$Path="$PSScriptRoot/../examples/volume.csv",
      [Parameter(Mandatory,ParameterSetName='Graph')][switch]$Online,
      [Parameter(Mandatory,ParameterSetName='Graph')][string]$PrivateDirectory)
$ErrorActionPreference='Stop'
if ($PSCmdlet.ParameterSetName -eq 'Graph') {
    if (!$Online) { throw 'Live reporting requires explicit opt-in.' }
    $dir=Get-Item -LiteralPath $PrivateDirectory -Force
    if (!$dir.PSIsContainer -or $dir.PSProvider.Name -ne 'FileSystem' -or
        ($dir.Attributes -band [IO.FileAttributes]::ReparsePoint)) { throw 'Expected a private directory.' }
    $repo=(Get-Item -LiteralPath "$PSScriptRoot/..").FullName + '\'
    if (($dir.FullName+'\').StartsWith($repo,[StringComparison]::OrdinalIgnoreCase)) { throw 'Choose a location outside this repository.' }
    $Path=Join-Path $dir.FullName ("volume-{0}-local.csv" -f [guid]::NewGuid().ToString('N'))
    if (!$PSCmdlet.ShouldProcess('Existing authorized Graph session','Save D7 aggregate usage report')) { return }
    Import-Module Microsoft.Graph.Reports -ErrorAction Stop
    if (!(Get-MgContext)) { throw 'No authorized session.' }
    $null=Get-MgReportEmailActivityCount -Period D7 -OutFile $Path -ErrorAction Stop
    Write-Verbose "The local report remains in $Path. Follow your retention policy."
}
$days=@{}
$clean=foreach ($row in (Import-Csv -LiteralPath $Path)) {
    $stamp=$row.'Report Date'
    if (!$stamp -or $row.'Report Period' -ne '7' -or $row.Send -notmatch '^\d+$' -or
        $row.Receive -notmatch '^\d+$' -or $days.ContainsKey($stamp)) { throw 'Unexpected daily record.' }
    $date=[datetime]::ParseExact($stamp,'yyyy-MM-dd',[Globalization.CultureInfo]::InvariantCulture)
    $days[$stamp]=$true
    [pscustomobject]@{Date=$date.ToString('yyyy-MM-dd');Sent=[long]$row.Send;Received=[long]$row.Receive}
}
if (!$days.Count) { throw 'No report rows.' }
$clean | Sort-Object Date
