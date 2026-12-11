# Read by 20-render (through terraform_remote_state) and by `make render`

output "vpc_id" {
  value = aws_vpc.lab.id
}

output "public_subnet_ids" {
  description = "Where render tasks run"
  value       = [for s in aws_subnet.public : s.id]
}

output "render_security_group_id" {
  value = aws_security_group.render.id
}

output "ecr_repository_url" {
  description = "Push target for the render image"
  value       = aws_ecr_repository.render.repository_url
}

output "uploads_bucket" {
  value = aws_s3_bucket.media["uploads"].id
}

output "renders_bucket" {
  value = aws_s3_bucket.media["renders"].id
}
