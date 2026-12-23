# AIOps decision log (exercise template)

Only paste synthetic or sanitized logs into an approved AI assistant. Never provide cloud account credentials, access keys, private keys, tokens, unredacted personal data, or confidential production information.

| Time | Sanitized evidence shared | AI classification / recommendation | Human validation and disposition | Approver |
| --- | --- | --- | --- | --- |
| `<actual time>` | `<sanitized health response, request ID, relevant log lines>` | `<summary, possible cause, remediation/runbook suggestion>` | `<validate against deployment + logs; accepted/rejected and why>` | `<name/time>` |

Human approval must be recorded before remediation. AI recommendations are hypotheses, not observed facts; no AI tool may autonomously change cloud infrastructure.

## Example of a safe prompt

> Using only this synthetic training log, summarize the failure, list likely causes as hypotheses, suggest read-only checks first, and draft a rollback runbook. Do not make infrastructure changes. Distinguish facts in the log from assumptions.
