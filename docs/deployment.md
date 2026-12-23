# Deployment checklist

## 1. Confirm the training sandbox

- Confirm the sandbox permits EC2, VPC/networking, S3, IAM roles/policies and OIDC provider creation, Systems Manager, CloudWatch alarms/dashboard, and SNS.
- Confirm allowed instance types, resource naming/tag policies, maximum spend, region `ap-south-1`, and whether an OIDC provider already exists.
- Use only the approved sandbox role/profile or CloudShell identity. Do not paste account credentials into GitHub, source files, terminal transcripts, or this repository.
- Ensure Terraform, AWS CLI v2, Git, Node.js 20+, Docker, and (for host configuration) Ansible are available.

## 2. Local checks

```bash
npm test
docker build -t greengrid-energy-portal:local .
docker run --rm -p 3000:3000 greengrid-energy-portal:local
```

Visit `http://localhost:3000/health` and the dashboard. This does not use AWS.

## 3. Review and provision

From `terraform/`, authenticate using the trainer-approved AWS mechanism, then:

```bash
terraform init
terraform validate
terraform plan -out=tfplan
terraform show tfplan
```

Set `team_tag`, `alarm_email` (optional), `admin_cidr` (optional, only if approved), and `ssh_key_name` (only with approved SSH access) using a local `terraform.tfvars` that is not committed. Review every planned IAM/network/billing change and ask the sandbox administrator/trainer before applying if any permission or policy is unclear.

```bash
terraform apply tfplan
terraform output
```

Save the non-secret output values for the demo. The account may already have a shared GitHub OIDC provider. This configuration reads (does not create or modify) the existing provider at `token.actions.githubusercontent.com`. The approved identity needs permission to read it and create/attach the project-specific deployment role and trust policy. Do not import, modify, or delete the shared provider.

Verify `http://<public_ip>/health`, `/version`, `/metrics`, and the dashboard. Capture plan/apply and health evidence without exposing credentials, keys, or state.

## 4. Configure GitHub OIDC deployment

1. Confirm the new repository is pushed to `main`.
2. Create GitHub Environment `demo`. Add required reviewers if the trainer requires manual approval.
3. Add repository **variables** (not secrets): `AWS_ROLE_ARN` from Terraform output `github_deploy_role_arn`, and `ARTIFACT_BUCKET` from `artifact_bucket`.
4. Review the workflow's AWS role trust subject and permissions. It trusts only this repository's `demo` environment. No long-lived AWS key should be added.
5. Run the `Deploy demo` workflow manually. Set `release_ref` to the branch/tag/commit to deploy (default `main`), leave `simulate_failure=false` for a healthy release, and keep the workflow URL as evidence.

If the account forbids OIDC/IAM provider creation, do not bypass the restriction. Keep CI tests/build working and ask the trainer for an approved role/trust configuration.

## 5. Ansible host configuration

Ansible SSH is **optional** and is disabled in the default security group. If the trainer approves it, apply with the administrator's single public-IP CIDR and an existing key pair, copy `ansible/inventory.ini.example` to the ignored `ansible/inventory.ini`, and replace its placeholders. Then:

```bash
ansible-galaxy collection install -r ansible/requirements.yml
ansible-playbook -i ansible/inventory.ini ansible/site.yml
ansible-playbook -i ansible/inventory.ini ansible/site.yml
```

The second run should report no changes after the initial configuration. Never commit the filled inventory or private key. If SSH is not permitted, demonstrate the repeatable host configuration using the trainer-approved management method; do not open SSH to `0.0.0.0/0`.

## 6. Cleanup

Save required screenshots, logs, run IDs, and evidence **outside** the resources that are about to be destroyed. Confirm no other group uses these resources, review `terraform plan -destroy`, then run `terraform destroy` from the same state and account. The S3 bucket is `force_destroy` for cleanup, so all object versions and artifacts in that project bucket will be deleted. Verify the resources are gone in the sandbox console and stop any local containers.
