[← Project overview](../README.md) · [Troubleshooting](troubleshooting.md) · [Security and rollback](security-considerations.md)

# Verifying report delivery in Azure Automation

**Implementation guide** · Runbook test

I worked in a separate test runbook, organized the report, investigated a PowerShell 5.1 module incompatibility and tested direct Graph delivery. The reconstruction takes anonymous group totals, handles multiple pages and renders HTML without reading anyone's mailbox.

![Page responses · Reporting window · Complete feed? · Discard partials · Render HTML](../diagrams/decision.svg)

**On this page**  
Reproduce the reporting stage · Define the adapter contract · Check the delivery stage · Optional extension · aggregate Graph activity · Technical references

## Reproduce the reporting stage

1. Start in a separate runbook or a local PowerShell session. Use fixed test data. The [response sequence](../examples/pages.json) has two data pages and an intervening throttle response. Each input row is a disjoint contribution for the same period.
2. Feed the samples into the aggregator. It advances the cursor only after a successful response, rejects cycles and limits attempts. Fixture mode skips the actual sleep. The adapter mode respects the supplied retry delay up to its run budget and aborts if that budget is too short.
3. Review totals and generate the attachment locally. The sample has 45 inbox and 23 sent items across three fictional teams. Team labels are HTML encoded. These figures describe the sample only.

```powershell
$rows = ./scripts/New-ActivityReport.ps1
$rows | Measure-Object Inbox,Sent -Sum
./scripts/New-ActivityReport.ps1 -AsHtml | Set-Content ./report-local.html -Encoding UTF8
./scripts/Get-DeliveryState.ps1 -StatusCode 202
./scripts/Get-DeliveryState.ps1 -StatusCode 202 -RecipientConfirmed
```

## Define the adapter contract

The runbook originally worked with mailbox activity. The public version starts after aggregation so no addresses, personnel structure or message data are required. The sample uses a local response format. It is not a raw Graph response.

```powershell
$read = {
    param($Cursor,$Attempt)
    [pscustomobject]@{
        Status = 200
        Items = @([pscustomobject]@{ Team='Lab'; Inbox=3; Sent=1 })
        Cursor = ''
    }
}
./scripts/New-ActivityReport.ps1 -ReadPage $read
```

For an authorized integration, give the adapter responsibility for authentication and safe endpoint validation. Map successful pages into `Items` and `Cursor`. Retain the service-supplied next link intact after validating the host. Convert a retry delay to seconds in `WaitSeconds`. Preserve the exact time window and avoid counting the same item on multiple pages.

## Check the delivery stage

In my first test, a mail module rejected `-MsalToken` and the expected credential object was empty. A later status line still printed success. I tested Graph delivery to a controlled recipient instead. A `202` response belongs in the **accepted** column. Confirm receipt in the pilot mailbox or authorized message trace before marking delivery complete. Keep the schedule disabled in the test copy.

## Optional extension · aggregate Graph activity

This independent portfolio addition reports daily sends and receives across the tenant. It does not recreate a person's mailbox or indicate productivity. Do not mix these event counts with the folder-based exercise.

```powershell
./scripts/Get-EmailVolume.ps1
```

The fixture returns two daily rows. For an approved connected test, install the Microsoft.Graph.Reports module in the runbook environment, authorize a suitable identity and establish the Graph session outside the script. Review the broad `Reports.Read.All` permission and applicable reporting roles with the service owner first. There is no sign-in or consent prompt in the offline path.

```powershell
$dir = Read-Host 'Private export directory outside the checkout'
./scripts/Get-EmailVolume.ps1 -Online -PrivateDirectory $dir -WhatIf
```

After authorization, omit `-WhatIf` to request a D7 aggregate report. The script saves the service CSV to the chosen directory and validates daily counts. The service may return incomplete recent dates. Check the refresh date, coverage and retention requirements before using the figures. No mailbox-read or send operation is involved.

[Graph report schema](https://learn.microsoft.com/en-us/graph/api/reportroot-getemailactivitycounts?view=graph-rest-1.0) · [PowerShell report command](https://learn.microsoft.com/en-us/powershell/module/microsoft.graph.reports/get-mgreportemailactivitycount?view=graph-powershell-1.0)

## Technical references

[Graph paging](https://learn.microsoft.com/en-us/graph/paging) · [Throttling](https://learn.microsoft.com/en-us/graph/throttling) · [sendMail response](https://learn.microsoft.com/en-us/graph/api/user-sendmail?view=graph-rest-1.0) · [Automation identity](https://learn.microsoft.com/en-us/azure/automation/enable-managed-identity-for-automation)
