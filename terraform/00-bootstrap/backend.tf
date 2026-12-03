# Chicken-and-egg: this layer creates the bucket its own state lives in.
#
# 1. First run: keep the block below commented out and apply with local state.
# 2. Uncomment it and run `terraform init -migrate-state` to move the state
#    into the bucket. From then on no state lives on disk.
#
# terraform {
#   backend "s3" {
#     bucket       = "cloud-platform-lab-tfstate-045878925532"
#     key          = "00-bootstrap/terraform.tfstate"
#     region       = "eu-north-1"
#     encrypt      = true
#     use_lockfile = true # S3 native locking, see ADR-002
#   }
# }
