output "state_bucket" {
  description = "Bucket that stores the Terraform state of every layer"
  value       = aws_s3_bucket.state.id
}

output "github_plan_role_arn" {
  description = "Role that GitHub Actions assumes via OIDC (role-to-assume in plan.yml)"
  value       = aws_iam_role.github_plan.arn
}
