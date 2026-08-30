# GitHub Actions OIDC trust: lets workflows in ONE repository assume an AWS role
# without any stored access keys.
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
    tags = { project = "aws-30-days", managed_by = "terraform" }
  }
}

variable "region" {
  type    = string
  default = "ap-south-1"
}

variable "github_repository" {
  description = "owner/name of the repository allowed to assume the role."
  type        = string
}

variable "allowed_ref" {
  description = "Git ref allowed to deploy. Pull requests get a different subject and are refused."
  type        = string
  default     = "refs/heads/main"
}

# One OIDC provider per account for GitHub. If it already exists, import it instead.
resource "aws_iam_openid_connect_provider" "github" {
  url            = "https://token.actions.githubusercontent.com"
  client_id_list = ["sts.amazonaws.com"]
}

data "aws_iam_policy_document" "trust" {
  statement {
    actions = ["sts:AssumeRoleWithWebIdentity"]

    principals {
      type        = "Federated"
      identifiers = [aws_iam_openid_connect_provider.github.arn]
    }

    condition {
      test     = "StringEquals"
      variable = "token.actions.githubusercontent.com:aud"
      values   = ["sts.amazonaws.com"]
    }

    # The most important line: only this repository and this branch.
    condition {
      test     = "StringEquals"
      variable = "token.actions.githubusercontent.com:sub"
      values   = ["repo:${var.github_repository}:ref:${var.allowed_ref}"]
    }
  }
}

resource "aws_iam_role" "github_deploy" {
  name                 = "aws30-github-deploy"
  assume_role_policy   = data.aws_iam_policy_document.trust.json
  max_session_duration = 3600
}

# Start read-only. Later days attach exactly what each pipeline needs.
resource "aws_iam_role_policy_attachment" "read_only" {
  role       = aws_iam_role.github_deploy.name
  policy_arn = "arn:aws:iam::aws:policy/ReadOnlyAccess"
}

output "role_arn" {
  description = "Put this in the workflow's role-to-assume."
  value       = aws_iam_role.github_deploy.arn
}
