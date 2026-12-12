# Read by `make render` (B4) to launch a task

output "cluster_name" {
  value = aws_ecs_cluster.render.name
}

output "task_definition" {
  description = "family:revision to pass to run-task"
  value       = "${aws_ecs_task_definition.render.family}:${aws_ecs_task_definition.render.revision}"
}

output "log_group" {
  value = aws_cloudwatch_log_group.render.name
}

output "image" {
  description = "Exact image the next renders use"
  value       = "${local.platform.ecr_repository_url}:${var.image_tag}"
}
