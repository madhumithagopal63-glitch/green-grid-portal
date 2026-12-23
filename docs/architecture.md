# Architecture and design notes

## Training deployment

```mermaid
flowchart LR
  Operator[Browser / demo audience] -->|HTTP :80| SG[Security group]
  SG --> EC2[Amazon Linux 2023 EC2 / Docker / GreenGrid portal]
  EC2 -->|SSM agent over HTTPS| SSM[AWS Systems Manager]
  EC2 -->|read release only| S3[(Private, encrypted, versioned S3)]
  GHA[GitHub Actions: tests + image artifact] -->|GitHub OIDC / STS| DeployRole[Scoped deploy role]
  DeployRole -->|upload release| S3
  DeployRole -->|Run Command| SSM
  EC2 -->|scheduled /health probe + custom metric| CW[CloudWatch app health, CPU/status dashboard + alarms]
  CW --> SNS[SNS email, optional]
```

**Network:** one VPC (`10.42.0.0/16`), one public `/24` subnet, internet gateway and default route. The demo needs public HTTP on port 80. SSH ingress is absent by default; optionally enable it only with an approved admin `/32` CIDR and an existing key pair. Outbound internet is required for package bootstrap and release access. This deliberately uses a single AZ and public IPv4 to fit a short, low-complexity demo; it is not production architecture.

**Identity:** EC2 uses an instance profile limited to Systems Manager core and read access to `releases/*` in its artifact bucket. The GitHub role trusts only this repository's `demo` GitHub Environment subject and receives artifact upload, command invocation, and instance discovery permissions. GitHub uses OIDC rather than a stored AWS key.

**Resources/tags:** VPC, subnet, IGW, route table, security group, EC2 `t3.micro`, encrypted 8 GiB gp3 root disk, random-suffixed private S3 bucket with versioning, instance profile/roles, CloudWatch dashboard/alarms, and SNS topic. A systemd timer probes the local application health endpoint once per minute and publishes a custom `GreenGrid/Portal` metric; an alarm fires on an unhealthy datapoint. Default tags: `Project=GreenGrid`, `Team=Solo`, `Environment=demo`, `ManagedBy=Terraform`. Change `team_tag` to the trainer's required value if needed.

## AWS / Azure service mapping

| Capability | AWS in this project | Azure equivalent |
| --- | --- | --- |
| Virtual network/subnet/routes | VPC, subnet, route table, IGW | VNet, subnet, route table, NAT/Internet |
| Virtual machine/firewall | EC2, security group | Virtual Machine, NSG |
| Deployment artifact storage | S3 | Blob Storage |
| VM identity/automation | IAM instance role, Systems Manager | Managed identity, Azure VM Run Command |
| CI federation | IAM OIDC provider and role | Workload identity federation / service connection |
| Monitoring/alerts | CloudWatch, SNS | Azure Monitor, Action Groups |
| Infrastructure as code | Terraform AWS provider | Terraform AzureRM provider |

## Cost and known risks

The output includes a rough-order estimate of **USD $10–$20/month if left running continuously**, not a quote. Verify current `ap-south-1` pricing, public IPv4 charges, training free-tier eligibility, transfer, monitoring, and any sandbox quotas before applying. Destroy immediately after the demonstration. Risks include single-instance/AZ failure, direct internet exposure, lack of TLS/custom domain, no autoscaling, no managed database, no production backup of application state, and dependence on sandbox permissions. The portal data is synthetic and statically defined.
