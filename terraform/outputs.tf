output "application_url" {
  description = "Public HTTP demo endpoint."
  value       = "http://${aws_instance.portal.public_ip}/"
}

output "instance_id" {
  description = "EC2 instance targeted by the OIDC deployment workflow."
  value       = aws_instance.portal.id
}

output "public_ip" {
  description = "Public IPv4 address used by the demo."
  value       = aws_instance.portal.public_ip
}

output "artifact_bucket" {
  description = "Private S3 bucket holding versioned release artifacts."
  value       = aws_s3_bucket.artifacts.bucket
}

output "github_deploy_role_arn" {
  description = "Set this value as GitHub repository variable AWS_ROLE_ARN."
  value       = aws_iam_role.github_deploy.arn
}

output "cloudwatch_dashboard" {
  description = "CloudWatch dashboard name."
  value       = aws_cloudwatch_dashboard.portal.dashboard_name
}

output "estimated_monthly_cost_note" {
  description = "Estimate only; confirm current regional prices and training-account pricing before apply."
  value       = "Single t3.micro EC2 + 8 GiB gp3 + public IPv4 + small S3 + CloudWatch/SNS; rough order of magnitude USD $10-$20/month if left running continuously in ap-south-1. Metering, taxes, free tier, and data transfer vary."
}
