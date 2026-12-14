Describe 'Runbook report contract' {
    It 'counts the second page once after throttling' {
        $r=@(& "$PSScriptRoot/../scripts/New-ActivityReport.ps1")
        if ($r.Count -ne 3 -or $r[2].Inbox -ne 22 -or $r[2].Sent -ne 10) { throw 'Wrong totals' }
    }
    It 'does not publish partial data' {
        $failed=$false
        try { & "$PSScriptRoot/../scripts/New-ActivityReport.ps1" -ReadPage { [pscustomobject]@{Status=403} } }
        catch { $failed=$_.Exception.Message -match 'unavailable' }
        if (!$failed) { throw 'Unexpected success' }
    }
    It 'rejects repeated cursors' {
        $failed=$false
        try { & "$PSScriptRoot/../scripts/New-ActivityReport.ps1" -ReadPage { [pscustomobject]@{Status=200;Items=@();Cursor='again'} } }
        catch { $failed=$_.Exception.Message -match 'Repeated' }
        if (!$failed) { throw 'Loop was not caught' }
    }
    It 'escapes untrusted report labels' {
        $html=& "$PSScriptRoot/../scripts/New-ActivityReport.ps1" -AsHtml -ReadPage {
            [pscustomobject]@{Status=200;Items=@([pscustomobject]@{Team='<B>';Inbox=0;Sent=2});Cursor=''}
        }
        if ($html -notmatch '&lt;B&gt;') { throw 'Encoding failure' }
    }
    It 'separates acceptance from receipt' {
        $r=& "$PSScriptRoot/../scripts/Get-DeliveryState.ps1" -StatusCode 202
        if ($r -ne 'Accepted for processing') { throw 'False success' }
    }
}


Describe 'Aggregate Graph report' {
    It 'accepts daily counts in chronological order' {
        $r=@(& "$PSScriptRoot/../scripts/Get-EmailVolume.ps1")
        if ($r.Count -ne 2 -or $r[0].Received -ne 21 -or $r[1].Sent -ne 12) { throw 'Bad daily counts' }
    }
    It 'rejects a duplicate report date' {
        $p=Join-Path (Get-Item TestDrive:\).FullName 'days.csv'
        @('Report Date,Report Period,Send,Receive','2026-05-01,7,2,2','2026-05-01,7,2,2') | Set-Content $p
        $held=$false
        try { & "$PSScriptRoot/../scripts/Get-EmailVolume.ps1" -Path $p } catch { $held=$true }
        if (!$held) { throw 'Duplicate date accepted' }
    }
}
