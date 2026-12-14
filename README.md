# Verifying report delivery in Azure Automation

![Azure Automation · Microsoft Graph · PowerShell · Exchange Online](diagrams/technologies.svg)

**Runbook test** · Cloud automation · [Implementation](documentation/implementation.md) · [Troubleshooting](documentation/troubleshooting.md) · [Security](documentation/security-considerations.md)

## Project overview

I maintained a weekly Microsoft 365 activity report. During testing, the runbook printed a success message even though the mail command had failed. I traced the problem to the delivery step and moved that step to Microsoft Graph.

### Business problem

A completed job, a generated report and a delivered message are three different events. A single success message concealed a broken handoff. Hierarchical formatting also made it important to keep presentation separate from directory changes.

### What I did

I worked in a separate test runbook, organized the report, investigated a PowerShell 5.1 module incompatibility and tested direct Graph delivery. The reconstruction takes anonymous group totals, handles multiple pages and renders HTML without reading anyone's mailbox.

## Results and business impact

My test produced the HTML report and Graph accepted the submission. I have no final confirmation of recurring delivery to every intended recipient. The example deliberately keeps the request state distinct from a confirmed receipt.

> **Evidence note** — The demonstration uses synthetic inputs. Its results are separate from my historical observations above.

## Architecture and workflow

```mermaid
flowchart TD
  A["Scheduled runbook"] --> B["Request a reporting window"]
  B --> C{"Page response"}
  C -->|Throttled| D["Respect retry delay"]
  D --> B
  C -->|Failure| E["Stop before publication"]
  C -->|Complete| F["Aggregate and encode HTML"]
  F --> G["Graph submission"]
  G --> H["Record acceptance"]
  H --> I["Confirm receipt separately"]
```

Only the paging and reporting stages run in the offline example.

## Implementation

Replay two disjoint data pages, validate the totals and render an encoded report. Record submission and receipt separately.

[Read the step-by-step guide](documentation/implementation.md) · [Workflow SVG](diagrams/workflow.svg) · [Decision diagram](diagrams/decision.svg)

### Run the demonstration

From the repository root, use Windows PowerShell 5.1 or PowerShell 7 on Windows. This command reads local examples and requires no tenant credentials.

```powershell
./scripts/New-ActivityReport.ps1 | Format-Table -AutoSize
```

![Synthetic PowerShell results for Cloud automation](screenshots/lab-results.png)

**How to read the result.** The first page contains 18 inbox items for Service desk. A simulated 429 delays the second page. The remaining four are added once, producing 22.

[Captured JSON](examples/observed.json) · [Standalone HTML report](examples/report.html) · [Test cases](tests/Project.Tests.ps1)

## Scripts and source code

| File | Purpose |
|---|---|
| [New-ActivityReport.ps1](scripts/New-ActivityReport.ps1) | Replays pages, validates counts and returns grouped records or an HTML document with `-AsHtml`. |
| [Get-DeliveryState.ps1](scripts/Get-DeliveryState.ps1) | Interprets a supplied HTTP result without submitting mail. Status 0 represents an unknown outcome. |
| [pages.json](examples/pages.json) | Synthetic success, throttle and continuation responses. No directory or mailbox access. |
| [Get-EmailVolume.ps1](scripts/Get-EmailVolume.ps1) | Reads aggregate daily email counts. The optional online mode requires an authorized Microsoft Graph Reports session. |

<details>
<summary>Verify the example and inspect the workflow</summary>

Run `./tests/Verify.ps1` from the project root with Pester installed. It parses the PowerShell files, compares the demonstration with the captured output and runs the [project tests](tests/Project.Tests.ps1). The [Windows workflow](.github/workflows/checks.yml) supports manual runs and relevant pull requests. It checks both PowerShell hosts and runs PSScriptAnalyzer when available.

Treat any optional connected step in the implementation guide as a separate lab exercise.

</details>

## Challenges and troubleshooting

**Report created but no email.** Review the first failed command and the module's supported parameters. Check whether the success line ran unconditionally. Record generation, acceptance and receipt independently.

[Review the other failure cases and validation steps](documentation/troubleshooting.md)

## Security considerations

**Data minimization.** The exercise requires no mailbox, credentials or Graph scopes. It emits team counts and an encoded HTML table. Do not commit exported messages, recipients, reporting hierarchies or private job logs.

[Deployment boundaries and rollback](documentation/security-considerations.md)

## What I learned

The final log line looked reassuring even when the mail command failed. Now I attach each success message to a specific operation and require a separate check at the receiving end. That also makes it easier to retry one failed stage.

### Skills demonstrated

Runbook debugging, REST APIs, OAuth application identity, pagination, throttling, HTML encoding and delivery validation.

### Future improvements

I would use a narrowly scoped managed identity where supported, store a run ID for reconciliation and alert on an incomplete window before scheduling the next report.

---

[Change log](CHANGELOG.md) · [Portfolio](https://github.com/hitslikeavan/hitslikeavan)
