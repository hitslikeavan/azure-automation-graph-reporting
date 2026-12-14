[← Project overview](../README.md) · [Implementation](implementation.md) · [Troubleshooting](troubleshooting.md)

# Security and rollback

**Data minimization.** The exercise requires no mailbox, credentials or Graph scopes. It emits team counts and an encoded HTML table. Do not commit exported messages, recipients, reporting hierarchies or private job logs.

**Identity.** For a real runbook, choose the least privileged identity for the approved reporting source and sender. Separate read access from mail submission, restrict mailbox scope with the administrators and verify an out-of-scope operation is denied. Never echo an authorization header or continuation URL.

**Rollback.** Pause the schedule, preserve a redacted run ID and restore the last tested runbook version. Reconcile accepted submissions before a retry. Route the next run to a designated test mailbox and confirm a single receipt before resuming.

## Scope of verification

The bundled test suite uses synthetic inputs and temporary local files. It does not check a live tenant, deploy software or change enterprise settings. The decision table and screenshot were produced for this portfolio. No production export is included.
