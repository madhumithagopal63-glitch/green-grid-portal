# Security and production-readiness checklist

Use this as a demo checklist and record actual results. The defaults intentionally favor a quick training deployment; they are not a production certification.

| Control | Demo implementation / check | Actual evidence |
| --- | --- | --- |
| Identity and least privilege | EC2 instance role limited to SSM core and release-object read; GitHub OIDC role limited to release upload, SSM command, and instance discovery. Confirm sandbox permits creating roles. | `<role policy review>` |
| Network | Public HTTP port 80; no SSH by default; optional SSH only with approved key and narrow admin CIDR. | `<security group review>` |
| Secrets | No cloud keys in GitHub; OIDC. No credentials or Terraform state in Git. | `<workflow permissions / repository check>` |
| Storage | Encrypted EC2 root volume; private, public-access-blocked, SSE-S3 encrypted and versioned S3 bucket. | `<Terraform output / bucket settings>` |
| Monitoring | CloudWatch application-health, EC2 CPU/status dashboard/alarms; SNS email is optional and requires subscription confirmation. App `/metrics`, health endpoint, JSON logs, and deployment health gate. | `<real dashboard, alarm, email evidence>` |
| Backup / recovery | Versioned release artifacts in S3 and prior image kept for rollback; no application database/state exists. | `<artifact versions / restore test>` |
| Change and rollback | CI tests before build/deploy, GitHub `demo` environment approval gate if configured, redeploy prior commit for rollback. | `<run URL / approval record>` |
| Cost and cleanup | Small VM and short runtime; review regional pricing, destroy after demo. | `<estimate / destroy confirmation>` |

## Known production gaps

Single EC2 host and AZ, public cleartext HTTP (no TLS), no domain/certificate, no load balancer/autoscaling, limited application metrics (health check is published to CloudWatch; request/error/latency metrics are only exposed on `/metrics`), no centralized shipping of container logs, no tested multi-AZ disaster recovery, and no protection against project operators with broad sandbox permissions. Do not present these as production-ready.
