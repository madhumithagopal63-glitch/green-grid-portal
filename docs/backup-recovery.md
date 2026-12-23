# Backup and recovery evidence

The application has no mutable business database; all facility data is synthetic and in source control. Recovery focuses on a known-good versioned release artifact and reproducible Terraform/Ansible configuration.

## Demonstration

1. After a successful CI build, confirm the release tar was uploaded under `s3://<artifact_bucket>/releases/<commit-sha>.tar`; record its S3 version ID and GitHub workflow run.
2. Trigger the approved failure exercise. Do not delete the known-good object.
3. Redeploy the prior successful commit using the manual GitHub workflow, which rebuilds the selected source revision, or use the verified stored artifact through the approved SSM procedure.
4. Verify `/health`, `/version`, and the dashboard. Record actual time, artifact/version ID, and output.
5. Save evidence outside the bucket before Terraform destroy. The bucket cleanup will delete all artifact versions.

| Evidence | Actual value / location |
| --- | --- |
| Known-good commit / workflow | `<fill in>` |
| S3 object and version ID | `<fill in>` |
| Recovery approval | `<fill in>` |
| Restored health/version | `<fill in>` |
| Recovery time | `<fill in>` |

This is release-artifact recovery, not full regional disaster recovery or backup of production business data.
