# GreenGrid Energy — Solar Farm Operations Portal

A small, dependency-free Node.js portal and AWS/DevOps mini-capstone. It uses synthetic facility data and is intended for a training environment, not production.

## Fast local demo

```bash
npm test
npm start
```

Open <http://localhost:3000>. Useful endpoints: `/health`, `/api/facilities`, `/api/summary`, `/version`, and `/metrics`. To demonstrate an application failure, stop the service with `Ctrl+C`, or run `APP_FAIL=true npm start` to keep the process running while health checks fail. Restore service with `npm start`.

Run the isolated Docker failure/recovery drill with `npm run demo:incident`. It builds a local image, proves `/health` returns 503 for the deliberately unhealthy container, then replaces it with a healthy container and verifies the 3-facility/690 kW summary. It records actual local output under `evidence/`; it never connects to AWS or touches cloud resources.

## AWS deployment

See [docs/deployment.md](docs/deployment.md) before provisioning. The intended AWS region is `ap-south-1`. Terraform provisions a small public-subnet EC2 host, encrypted/versioned S3 release storage, least-privilege instance and GitHub OIDC roles, and CloudWatch alarms/dashboard. HTTP is public for the demo; SSH is disabled unless an approved administrator CIDR and existing EC2 key pair are explicitly supplied. No AWS credentials belong in this repository or chat.

```bash
cd terraform
terraform init
terraform plan -out=tfplan
# Review tfplan and expected training-account permissions/costs before applying.
terraform apply tfplan
```

The GitHub Actions deployment workflow requires the Terraform-created role ARN in repository variable `AWS_ROLE_ARN`. Configure a GitHub Environment named `demo` and add required reviewers if the trainer expects a human approval gate. The workflow uses OIDC, uploads an image artifact to the private S3 bucket, and deploys through Systems Manager; it does not use SSH keys or long-lived AWS keys.

Destroy resources when the demonstration and evidence collection are complete:

```bash
cd terraform
terraform plan -destroy
# Review the destroy plan and ensure any evidence/artifacts you need are saved.
terraform destroy
```

The S3 bucket is configured for Terraform-managed cleanup, so destruction permanently deletes its stored release artifacts. Never destroy resources belonging to another team.

## Repository map

| Path | Purpose |
| --- | --- |
| `app/`, `public/`, `test/` | Portal, static dashboard, and automated tests |
| `Dockerfile` | Container image |
| `terraform/` | AWS infrastructure, IAM/OIDC, monitoring, outputs |
| `ansible/` | Repeatable host configuration playbook and role |
| `.github/workflows/` | CI and gated OIDC deployment |
| `docs/` | Architecture, operations, incident, security, backup, cost, and AI evidence templates |
| `evidence/` | Sanitized local Docker drill output; AWS evidence must be captured after authorized deployment |

## Evidence and honest limitations

The repository includes templates and synthetic examples, not proof that a cloud account was provisioned or that an alert was delivered. Capture real plan/apply, pipeline, dashboard, alert, incident, approval, rollback, and recovery evidence during your own authorized demo. Review [the runbook](docs/runbook.md) and [limitations](docs/production-readiness.md) before presenting. This single-instance, single-AZ demonstration is not highly available.
