#requires -Version 5.1
# Map a sendMail response to an operational state. Never automatically resend.
[CmdletBinding()]
param([ValidateRange(0,599)][int]$StatusCode=202,[switch]$RecipientConfirmed)
if ($StatusCode -eq 202) {
    if ($RecipientConfirmed) { 'Confirmed by recipient' } else { 'Accepted for processing' }
} elseif ($StatusCode -eq 0 -or $StatusCode -ge 500) { 'Unknown - reconcile first' }
elseif ($StatusCode -eq 429) { 'Throttled - defer' }
else { 'Unexpected response - inspect' }
