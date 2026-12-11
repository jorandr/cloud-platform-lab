# Repository for the render image (ADR-004).
# Immutable tags: every image is tagged with the template's git commit, so a
# tag always means exactly one image and a render can be traced to its code.
resource "aws_ecr_repository" "render" {
  name                 = "render"
  image_tag_mutability = "IMMUTABLE"

  image_scanning_configuration {
    scan_on_push = true # basic scanning is free
  }
}

# The image is ~2.4 GB, so storage is the cost to watch:
# keep the last 3 images and drop untagged layers after a day.
resource "aws_ecr_lifecycle_policy" "render" {
  repository = aws_ecr_repository.render.name

  policy = jsonencode({
    rules = [
      {
        rulePriority = 1
        description  = "Drop untagged images after 1 day"
        selection = {
          tagStatus   = "untagged"
          countType   = "sinceImagePushed"
          countUnit   = "days"
          countNumber = 1
        }
        action = { type = "expire" }
      },
      {
        rulePriority = 2
        description  = "Keep only the last 3 images"
        selection = {
          tagStatus   = "any"
          countType   = "imageCountMoreThan"
          countNumber = 3
        }
        action = { type = "expire" }
      },
    ]
  })
}
