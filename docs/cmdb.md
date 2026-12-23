# Mini CMDB / resource inventory

Populate actual resource identifiers, region, tags, and status after the reviewed Terraform apply. Do not copy sensitive state contents into this file.

| Resource type | Terraform address | Name/tag | Region | Purpose | Actual ID/status |
| --- | --- | --- | --- | --- | --- |
| VPC / subnet / route | `aws_vpc.portal`, `aws_subnet.public`, `aws_route_table.public` | `greengrid-demo-*` | `ap-south-1` | Isolated demo network with public route | `<fill after apply>` |
| Security group | `aws_security_group.portal` | `greengrid-demo-portal` | `ap-south-1` | Public HTTP; SSH off by default | `<fill after apply>` |
| EC2 | `aws_instance.portal` | `greengrid-demo-portal` | `ap-south-1` | Docker host | `<fill after apply>` |
| S3 bucket | `aws_s3_bucket.artifacts` | Random-suffixed GreenGrid name | `ap-south-1` | Private encrypted versioned releases | `<fill after apply>` |
| IAM roles | `aws_iam_role.ec2`, `aws_iam_role.github_deploy` | Random-suffixed GreenGrid roles | Global | SSM host access and GitHub OIDC deployment | `<fill after apply>` |
| Monitoring | CloudWatch dashboard, alarms, SNS topic | `GreenGrid-demo` | `ap-south-1` | CPU/status visibility and alerts | `<fill after apply>` |

After `terraform destroy`, update resource status to `Destroyed` and capture the actual completion evidence.
