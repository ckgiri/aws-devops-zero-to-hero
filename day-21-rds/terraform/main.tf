# Day 21: PostgreSQL on Amazon RDS with the master password in Secrets Manager,
# plus a small client instance reached through Session Manager.

terraform {
  required_version = ">= 1.10"
  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = "~> 6.0"
    }
  }
}

provider "aws" {
  region = var.region
  default_tags {
    tags = {
      project = "aws-30-days"
      Day     = "21"
    }
  }
}

variable "region" {
  type    = string
  default = "us-east-1"
}

variable "multi_az" {
  description = "Standby in a second zone. Doubles the cost; try it for one hour only"
  type        = bool
  default     = false
}

data "aws_vpc" "default" {
  default = true
}

data "aws_subnets" "default" {
  filter {
    name   = "vpc-id"
    values = [data.aws_vpc.default.id]
  }
}

data "aws_ssm_parameter" "al2023" {
  name = "/aws/service/ami-amazon-linux-latest/al2023-ami-kernel-default-x86_64"
}

# --- Network access: only the client security group reaches port 5432 ---

resource "aws_security_group" "client" {
  name        = "aws30-db-client"
  description = "Instances allowed to reach the database"
  vpc_id      = data.aws_vpc.default.id
}

resource "aws_vpc_security_group_egress_rule" "client_all" {
  security_group_id = aws_security_group.client.id
  cidr_ipv4         = "0.0.0.0/0"
  ip_protocol       = "-1"
}

resource "aws_security_group" "db" {
  name        = "aws30-db"
  description = "PostgreSQL from aws30-db-client only"
  vpc_id      = data.aws_vpc.default.id
}

resource "aws_vpc_security_group_ingress_rule" "db_from_client" {
  security_group_id            = aws_security_group.db.id
  referenced_security_group_id = aws_security_group.client.id
  ip_protocol                  = "tcp"
  from_port                    = 5432
  to_port                      = 5432
}

resource "aws_db_subnet_group" "main" {
  name       = "aws30-db"
  subnet_ids = data.aws_subnets.default.ids
}

resource "aws_db_parameter_group" "pg" {
  name   = "aws30-pg17"
  family = "postgres17"

  parameter {
    name  = "log_min_duration_statement"
    value = "500"
  }

  parameter {
    name         = "rds.force_ssl"
    value        = "1"
    apply_method = "pending-reboot"
  }
}

resource "aws_db_instance" "main" {
  identifier     = "aws30-db"
  engine         = "postgres"
  engine_version = "17"
  instance_class = "db.t4g.micro"

  allocated_storage     = 20
  max_allocated_storage = 50
  storage_type          = "gp3"
  storage_encrypted     = true

  db_name                     = "appdb"
  username                    = "app_admin"
  manage_master_user_password = true

  db_subnet_group_name   = aws_db_subnet_group.main.name
  vpc_security_group_ids = [aws_security_group.db.id]
  parameter_group_name   = aws_db_parameter_group.pg.name
  publicly_accessible    = false
  multi_az               = var.multi_az

  backup_retention_period         = 1
  backup_window                   = "03:00-03:30"
  maintenance_window              = "sun:04:00-sun:04:30"
  enabled_cloudwatch_logs_exports = ["postgresql"]
  performance_insights_enabled    = true
  auto_minor_version_upgrade      = true

  # Lab settings. In production: deletion_protection = true, final snapshot kept.
  deletion_protection = false
  skip_final_snapshot = true
  apply_immediately   = true
}

# --- Client instance with psql, reached through Session Manager ---

resource "aws_iam_role" "client" {
  name = "aws30-db-client"
  assume_role_policy = jsonencode({
    Version = "2012-10-17"
    Statement = [{
      Effect    = "Allow"
      Principal = { Service = "ec2.amazonaws.com" }
      Action    = "sts:AssumeRole"
    }]
  })
}

resource "aws_iam_role_policy_attachment" "client_ssm" {
  role       = aws_iam_role.client.name
  policy_arn = "arn:aws:iam::aws:policy/AmazonSSMManagedInstanceCore"
}

resource "aws_iam_role_policy" "client_secret" {
  name = "read-db-secret"
  role = aws_iam_role.client.id
  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [{
      Effect   = "Allow"
      Action   = "secretsmanager:GetSecretValue"
      Resource = aws_db_instance.main.master_user_secret[0].secret_arn
    }]
  })
}

resource "aws_iam_instance_profile" "client" {
  name = "aws30-db-client"
  role = aws_iam_role.client.name
}

resource "aws_instance" "client" {
  ami                    = data.aws_ssm_parameter.al2023.value
  instance_type          = "t3.micro"
  iam_instance_profile   = aws_iam_instance_profile.client.name
  vpc_security_group_ids = [aws_security_group.client.id]
  user_data              = "#!/bin/bash\ndnf install -y postgresql17 jq\n"

  metadata_options {
    http_tokens = "required"
  }

  tags = { Name = "aws30-db-client" }
}

output "db_endpoint" {
  value = aws_db_instance.main.address
}

output "db_secret_arn" {
  value = aws_db_instance.main.master_user_secret[0].secret_arn
}

output "client_instance_id" {
  value = aws_instance.client.id
}
