[← Project overview](../README.md) · [Implementation](implementation.md) · [Security and rollback](security-considerations.md)

# Troubleshooting guide

A completed job, a generated report and a delivered message are three different events. A single success message concealed a broken handoff. Hierarchical formatting also made it important to keep presentation separate from directory changes.

| Symptom | How I would isolate it | Validation |
|---|---|---|
| Report created but no email | Review the first failed command and the module's supported parameters. Check whether the success line ran unconditionally. | Record generation, acceptance and receipt independently. |
| Throttle on a later page | Retry the same cursor within a bounded budget. Do not add partial results again. | The sample totals remain 45 and 23 after replay. |
| Process ends after the first page | Follow the validated continuation until it is empty. Reject a repeated cursor. | An injected loop terminates without publishing a partial file. |
| Timeout after submission | Treat the outcome as unknown. A blind retry may duplicate a message. | Reconcile the run ID with authorized delivery evidence. |

## Reproduce the decision

![Annotated synthetic output](../screenshots/lab-results.png)

The first page contains 18 inbox items for Service desk. A simulated 429 delays the second page. The remaining four are added once, producing 22.

[Inspect the captured rows](../examples/observed.json) · [Open the test cases](../tests/Project.Tests.ps1)

## Historical boundary

My test produced the HTML report and Graph accepted the submission. I have no final confirmation of recurring delivery to every intended recipient. The example deliberately keeps the request state distinct from a confirmed receipt.
