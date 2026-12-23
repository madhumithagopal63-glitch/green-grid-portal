variable "aws_region" {
  description = "AWS region for all demonstration resources."
  type        = string
  default     = "ap-south-1"
}

variable "environment" {
  description = "Environment tag used for resources and deployment targeting."
  type        = string
  default     = "demo"
}

variable "team_tag" {
  description = "Trainer-approved Team tag value."
  type        = string
  default     = "Solo"
}

variable "github_repository" {
  description = "GitHub owner/repository allowed to assume the deployment role."
  type        = string
  default     = "madhumithagopal63-glitch/greengrid-energy-portal"
}

variable "instance_type" {
  description = "Small demonstration EC2 size; check sandbox allow-lists."
  type        = string
  default     = "t3.micro"
}

variable "alarm_email" {
  description = "Optional email for alarm notifications; confirm SNS subscription after apply."
  type        = string
  default     = ""
}

variable "admin_cidr" {
  description = "Optional approved single-IP CIDR for SSH. Empty disables SSH ingress."
  type        = string
  default     = ""
  validation {
    condition     = var.admin_cidr == "" || can(cidrnetmask(var.admin_cidr))
    error_message = "admin_cidr must be empty or a valid IPv4 CIDR."
  }
}

variable "ssh_key_name" {
  description = "Optional existing EC2 key pair name; required together with admin_cidr to enable SSH."
  type        = string
  default     = ""
}
