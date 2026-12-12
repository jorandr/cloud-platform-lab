# A cluster on Fargate is only a name to group tasks: it costs nothing and runs
# nothing by itself. Tasks start with `make render` and stop when the reel is done.
resource "aws_ecs_cluster" "render" {
  name = "render"

  # Container Insights adds CloudWatch metrics that cost money; week 5 decides
  setting {
    name  = "containerInsights"
    value = "disabled"
  }
}

resource "aws_ecs_cluster_capacity_providers" "render" {
  cluster_name       = aws_ecs_cluster.render.name
  capacity_providers = ["FARGATE", "FARGATE_SPOT"]

  default_capacity_provider_strategy {
    capacity_provider = "FARGATE"
    weight            = 1
  }
}

resource "aws_cloudwatch_log_group" "render" {
  name              = "/ecs/render"
  retention_in_days = 7 # logs never pile up (cost trap from the plan)
}

resource "aws_ecs_task_definition" "render" {
  family                   = "render"
  requires_compatibilities = ["FARGATE"]
  network_mode             = "awsvpc"
  cpu                      = 4096 # 4 vCPU
  memory                   = 8192 # 8 GB, same as Docker on the Mac
  execution_role_arn       = aws_iam_role.execution.arn
  task_role_arn            = aws_iam_role.task.arn

  # Graviton: ~20 % cheaper than x86 and the image is built for it (ADR-004)
  runtime_platform {
    operating_system_family = "LINUX"
    cpu_architecture        = "ARM64"
  }

  container_definitions = jsonencode([
    {
      name      = "render"
      image     = "${local.platform.ecr_repository_url}:${var.image_tag}"
      essential = true

      # The reel folder is passed at run time: run-task --overrides command=["facturas"]
      environment = [
        { name = "UPLOADS_BUCKET", value = local.platform.uploads_bucket },
        { name = "RENDERS_BUCKET", value = local.platform.renders_bucket },
      ]

      logConfiguration = {
        logDriver = "awslogs"
        options = {
          awslogs-group         = aws_cloudwatch_log_group.render.name
          awslogs-region        = var.region
          awslogs-stream-prefix = "render"
        }
      }
    }
  ])
}
