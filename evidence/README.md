# Evidence

`local-incident-*.log` files are actual outputs from the repository's local Docker failure/recovery drill. They prove only local application/container behavior; they are **not** AWS deployment, CloudWatch alarm, trainer approval, or production evidence.

When sandbox permissions are available, capture genuine Terraform plan/apply and destroy output, GitHub Actions approval/deployment/rollback run URLs, public health checks, CloudWatch alarm/dashboard evidence, and the trainer-approved incident timeline. Keep credentials, access tokens, private keys, Terraform state, and sensitive account details out of this directory.
