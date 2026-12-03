output "state_bucket" {
  description = "Bucket that stores the Terraform state of every layer"
  value       = aws_s3_bucket.state.id
}
