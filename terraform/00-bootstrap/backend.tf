# Chicken-and-egg: this layer creates the bucket its own state lives in.
# It was applied once with local state, then migrated here with
# `terraform init -migrate-state`. No state lives on disk anymore.
terraform {
  backend "s3" {
    bucket       = "cloud-platform-lab-tfstate-045878925532"
    key          = "00-bootstrap/terraform.tfstate"
    region       = "eu-north-1"
    encrypt      = true
    use_lockfile = true # S3 native locking, see ADR-002
  }
}
