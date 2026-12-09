terraform {
  required_version = ">= 1.11"

  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = "~> 6.0"
    }
  }

  # Same state bucket as 00-bootstrap, one key per layer
  backend "s3" {
    bucket       = "cloud-platform-lab-tfstate-045878925532"
    key          = "10-platform/terraform.tfstate"
    region       = "eu-north-1"
    encrypt      = true
    use_lockfile = true
  }
}

provider "aws" {
  region              = var.region
  allowed_account_ids = [var.lab_account_id]

  default_tags {
    tags = {
      Project   = "cloud-platform-lab"
      Layer     = "10-platform"
      ManagedBy = "terraform"
    }
  }
}
