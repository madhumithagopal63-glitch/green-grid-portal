data "aws_caller_identity" "current" {}

data "aws_iam_openid_connect_provider" "github" {
  arn = "arn:aws:iam::${data.aws_caller_identity.current.account_id}:oidc-provider/token.actions.githubusercontent.com"
}

data "aws_ami" "amazon_linux" {
  most_recent = true
  owners      = ["amazon"]
  filter {
    name   = "name"
    values = ["al2023-ami-2023.*-x86_64"]
  }
  filter {
    name   = "architecture"
    values = ["x86_64"]
  }
}

resource "random_id" "suffix" {
  byte_length = 3
}

resource "aws_vpc" "portal" {
  cidr_block           = "10.42.0.0/16"
  enable_dns_support   = true
  enable_dns_hostnames = true
  tags                 = { Name = "greengrid-${var.environment}-vpc" }
}

resource "aws_internet_gateway" "portal" {
  vpc_id = aws_vpc.portal.id
  tags   = { Name = "greengrid-${var.environment}-igw" }
}

data "aws_availability_zones" "available" {
  state = "available"
}

resource "aws_subnet" "public" {
  vpc_id                  = aws_vpc.portal.id
  cidr_block              = "10.42.1.0/24"
  availability_zone       = data.aws_availability_zones.available.names[0]
  map_public_ip_on_launch = true
  tags                    = { Name = "greengrid-${var.environment}-public-subnet" }
}

resource "aws_route_table" "public" {
  vpc_id = aws_vpc.portal.id
  route {
    cidr_block = "0.0.0.0/0"
    gateway_id = aws_internet_gateway.portal.id
  }
  tags = { Name = "greengrid-${var.environment}-public-routes" }
}

resource "aws_route_table_association" "public" {
  subnet_id      = aws_subnet.public.id
  route_table_id = aws_route_table.public.id
}

resource "aws_security_group" "portal" {
  name        = "greengrid-${var.environment}-portal"
  description = "Public HTTP demo; SSH is opt-in and CIDR-restricted."
  vpc_id      = aws_vpc.portal.id
  ingress {
    description = "Public demo portal"
    from_port   = 80
    to_port     = 80
    protocol    = "tcp"
    cidr_blocks = ["0.0.0.0/0"]
  }
  dynamic "ingress" {
    for_each = var.admin_cidr != "" && var.ssh_key_name != "" ? [var.admin_cidr] : []
    content {
      description = "Restricted administrator SSH"
      from_port   = 22
      to_port     = 22
      protocol    = "tcp"
      cidr_blocks = [ingress.value]
    }
  }
  egress {
    from_port   = 0
    to_port     = 0
    protocol    = "-1"
    cidr_blocks = ["0.0.0.0/0"]
  }
  tags = { Name = "greengrid-${var.environment}-http-sg" }
}

resource "aws_s3_bucket" "artifacts" {
  bucket        = "greengrid-${data.aws_caller_identity.current.account_id}-${var.aws_region}-${random_id.suffix.hex}"
  force_destroy = true
  tags          = { Name = "greengrid-${var.environment}-artifacts" }
}

resource "aws_s3_bucket_public_access_block" "artifacts" {
  bucket                  = aws_s3_bucket.artifacts.id
  block_public_acls       = true
  block_public_policy     = true
  ignore_public_acls      = true
  restrict_public_buckets = true
}

resource "aws_s3_bucket_server_side_encryption_configuration" "artifacts" {
  bucket = aws_s3_bucket.artifacts.id
  rule {
    apply_server_side_encryption_by_default {
      sse_algorithm = "AES256"
    }
  }
}

resource "aws_s3_bucket_versioning" "artifacts" {
  bucket = aws_s3_bucket.artifacts.id
  versioning_configuration {
    status = "Enabled"
  }
}

resource "aws_iam_role" "ec2" {
  name = "greengrid-${var.environment}-ec2-${random_id.suffix.hex}"
  assume_role_policy = jsonencode({
    Version = "2012-10-17"
    Statement = [{
      Effect    = "Allow"
      Principal = { Service = "ec2.amazonaws.com" }
      Action    = "sts:AssumeRole"
    }]
  })
  tags = { Name = "greengrid-${var.environment}-ec2-role" }
}

resource "aws_iam_role_policy_attachment" "ssm_core" {
  role       = aws_iam_role.ec2.name
  policy_arn = "arn:aws:iam::aws:policy/AmazonSSMManagedInstanceCore"
}

resource "aws_iam_role_policy" "artifact_read" {
  name = "read-greengrid-release-artifacts"
  role = aws_iam_role.ec2.id
  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [{
      Effect   = "Allow"
      Action   = ["s3:GetObject"]
      Resource = "${aws_s3_bucket.artifacts.arn}/releases/*"
    }]
  })
}

resource "aws_iam_role_policy" "health_metric" {
  name = "publish-greengrid-health-metric"
  role = aws_iam_role.ec2.id
  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [{
      Effect   = "Allow"
      Action   = ["cloudwatch:PutMetricData"]
      Resource = "*"
      Condition = {
        StringEquals = { "cloudwatch:namespace" = "GreenGrid/Portal" }
      }
    }]
  })
}

resource "aws_iam_instance_profile" "ec2" {
  name = "greengrid-${var.environment}-ec2-${random_id.suffix.hex}"
  role = aws_iam_role.ec2.name
}

resource "aws_instance" "portal" {
  ami                         = data.aws_ami.amazon_linux.id
  instance_type               = var.instance_type
  subnet_id                   = aws_subnet.public.id
  vpc_security_group_ids      = [aws_security_group.portal.id]
  iam_instance_profile        = aws_iam_instance_profile.ec2.name
  associate_public_ip_address = true
  key_name                    = var.ssh_key_name != "" && var.admin_cidr != "" ? var.ssh_key_name : null
  user_data                   = <<-USERDATA
    #!/bin/bash
    set -euxo pipefail
    dnf install -y docker curl awscli-2
    systemctl enable --now docker
    usermod -aG docker ec2-user
    mkdir -p /opt/greengrid

    cat > /usr/local/bin/greengrid-healthcheck <<'SCRIPT'
    #!/bin/bash
    set -euo pipefail
    if ! docker inspect --format '{{.State.Running}}' greengrid-portal 2>/dev/null | grep -qx true; then
      exit 0
    fi
    if curl --fail --silent --max-time 5 http://127.0.0.1/health >/dev/null; then
      failed=0
    else
      failed=1
    fi
    aws cloudwatch put-metric-data --namespace GreenGrid/Portal --metric-name HealthCheckFailed --value "$failed" --unit Count
    SCRIPT
    chmod 0755 /usr/local/bin/greengrid-healthcheck

    cat > /etc/systemd/system/greengrid-healthcheck.service <<'UNIT'
    [Unit]
    Description=Publish GreenGrid application health metric
    After=docker.service

    [Service]
    Type=oneshot
    ExecStart=/usr/local/bin/greengrid-healthcheck
    UNIT

    cat > /etc/systemd/system/greengrid-healthcheck.timer <<'UNIT'
    [Unit]
    Description=Check GreenGrid application health every minute

    [Timer]
    OnBootSec=90s
    OnUnitActiveSec=60s
    Unit=greengrid-healthcheck.service

    [Install]
    WantedBy=timers.target
    UNIT
    systemctl daemon-reload
    systemctl enable --now greengrid-healthcheck.timer
  USERDATA
  user_data_replace_on_change = true
  root_block_device {
    encrypted   = true
    volume_type = "gp3"
    volume_size = 8
  }
  metadata_options {
    http_endpoint               = "enabled"
    http_tokens                 = "required"
    http_put_response_hop_limit = 1
  }
  tags = {
    Name        = "greengrid-${var.environment}-portal"
    Project     = "GreenGrid"
    Environment = var.environment
  }
  depends_on = [
    aws_iam_role_policy_attachment.ssm_core,
    aws_iam_role_policy.artifact_read,
    aws_iam_role_policy.health_metric
  ]
}

resource "aws_iam_role" "github_deploy" {
  name = "greengrid-${var.environment}-github-deploy-${random_id.suffix.hex}"
  assume_role_policy = jsonencode({
    Version = "2012-10-17"
    Statement = [{
      Effect    = "Allow"
      Principal = { Federated = data.aws_iam_openid_connect_provider.github.arn }
      Action    = "sts:AssumeRoleWithWebIdentity"
      Condition = {
        StringEquals = { "token.actions.githubusercontent.com:aud" = "sts.amazonaws.com" }
        StringLike   = { "token.actions.githubusercontent.com:sub" = "repo:${var.github_repository}:environment:demo" }
      }
    }]
  })
  tags = { Name = "greengrid-${var.environment}-github-deploy-role" }
}

resource "aws_iam_role_policy" "github_deploy" {
  name = "deploy-greengrid-via-ssm"
  role = aws_iam_role.github_deploy.id
  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Effect   = "Allow"
        Action   = ["s3:PutObject"]
        Resource = "${aws_s3_bucket.artifacts.arn}/releases/*"
      },
      {
        Effect = "Allow"
        Action = ["ssm:SendCommand"]
        Resource = [
          "arn:aws:ssm:${var.aws_region}::document/AWS-RunShellScript",
          aws_instance.portal.arn
        ]
      },
      {
        Effect   = "Allow"
        Action   = ["ssm:GetCommandInvocation"]
        Resource = "*"
      },
      {
        Effect   = "Allow"
        Action   = ["ec2:DescribeInstances"]
        Resource = "*"
      }
    ]
  })
}
