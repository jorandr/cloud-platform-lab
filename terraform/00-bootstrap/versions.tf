terraform {
  # 1.11+ for S3 native state locking (use_lockfile), no DynamoDB table needed
  required_version = ">= 1.11"

  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = "~> 6.0"
    }
  }
}

provider "aws" {
  region = var.region

  # Refuse to run against any account other than the lab account
  # (the management account shares the same SSO role name)
  allowed_account_ids = [var.lab_account_id]

  default_tags {
    tags = {
      Project   = "cloud-platform-lab"
      Layer     = "00-bootstrap"
      ManagedBy = "terraform"
    }
  }
}
