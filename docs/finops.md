# FinOps estimate and cleanup

**Estimate only:** `terraform output estimated_monthly_cost_note` reports a rough USD $10–$20/month continuous-runtime order of magnitude. Before apply, verify current AWS pricing in `ap-south-1`, training account quotas/free tier, public IPv4 pricing, storage, CloudWatch, SNS, and data transfer. Actual account billing is authoritative; do not treat the estimate as a quote.

| Resource | Cost driver | Utilization / recommendation | Approval |
| --- | --- | --- | --- |
| EC2 `t3.micro` | Running hours, EBS, public IPv4, transfer | Training demo; stop/destroy after evidence. Check CPU dashboard before any resizing. | Trainer approval before resize/delete |
| 8 GiB gp3 root disk | Provisioned storage | Small demo disk; retain only as long as needed. | Terraform destroy review |
| S3 artifact bucket | Stored versioned image objects/requests | Keep only last known-good releases; bucket is emptied on approved `terraform destroy`. | Save needed evidence first |
| CloudWatch dashboard/alarms | Dashboard/metric/alarm usage | CPU/status alarms and dashboard are low volume; inspect actual bill/console. | Review before additions |
| SNS topic/subscription | Notifications | Optional email; confirm subscription; remove with stack. | Subscriber consent |

No utilization, billed cost, or approval is claimed until recorded in the sandbox. Before resizing/deleting, review ownership tags and obtain trainer approval. Cleanup steps and destructive S3 behavior are in [deployment.md](deployment.md#6-cleanup).
