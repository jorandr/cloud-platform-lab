# Two roles, two jobs (ADR-006):
# - execution role: used by ECS itself to start the task (pull the image, ship logs)
# - task role: used by the code inside the container (read takes, write the reel)
# The render code never gets ECR or log permissions, and ECS never gets the buckets.

# Only ECS tasks of this account can assume these roles (confused deputy protection)
data "aws_iam_policy_document" "ecs_tasks_trust" {
  statement {
    actions = ["sts:AssumeRole"]

    principals {
      type        = "Service"
      identifiers = ["ecs-tasks.amazonaws.com"]
    }

    condition {
      test     = "StringEquals"
      variable = "aws:SourceAccount"
      values   = [var.lab_account_id]
    }
  }
}

# --- Execution role ---------------------------------------------------------

resource "aws_iam_role" "execution" {
  name               = "render-execution"
  description        = "ECS: pull the render image and write its logs"
  assume_role_policy = data.aws_iam_policy_document.ecs_tasks_trust.json
}

data "aws_iam_policy_document" "execution" {
  # GetAuthorizationToken has no resource-level permissions: "*" is the only option
  statement {
    sid       = "EcrLogin"
    actions   = ["ecr:GetAuthorizationToken"]
    resources = ["*"]
  }

  statement {
    sid       = "PullRenderImage"
    actions   = ["ecr:BatchGetImage", "ecr:GetDownloadUrlForLayer", "ecr:BatchCheckLayerAvailability"]
    resources = ["arn:aws:ecr:${var.region}:${var.lab_account_id}:repository/render"]
  }

  statement {
    sid       = "WriteRenderLogs"
    actions   = ["logs:CreateLogStream", "logs:PutLogEvents"]
    resources = ["${aws_cloudwatch_log_group.render.arn}:*"]
  }
}

resource "aws_iam_role_policy" "execution" {
  name   = "pull-image-and-log"
  role   = aws_iam_role.execution.id
  policy = data.aws_iam_policy_document.execution.json
}

# --- Task role --------------------------------------------------------------

resource "aws_iam_role" "task" {
  name               = "render-task"
  description        = "Render code: read takes from uploads, write reels to renders"
  assume_role_policy = data.aws_iam_policy_document.ecs_tasks_trust.json
}

data "aws_iam_policy_document" "task" {
  # aws s3 sync lists the reel folder before downloading it
  statement {
    sid       = "ListUploads"
    actions   = ["s3:ListBucket"]
    resources = ["arn:aws:s3:::${local.platform.uploads_bucket}"]
  }

  statement {
    sid       = "ReadTakes"
    actions   = ["s3:GetObject"]
    resources = ["arn:aws:s3:::${local.platform.uploads_bucket}/*"]
  }

  # Write only: the task cannot read, list or delete finished reels
  statement {
    sid       = "WriteReels"
    actions   = ["s3:PutObject", "s3:AbortMultipartUpload"]
    resources = ["arn:aws:s3:::${local.platform.renders_bucket}/*"]
  }
}

resource "aws_iam_role_policy" "task" {
  name   = "read-takes-write-reels"
  role   = aws_iam_role.task.id
  policy = data.aws_iam_policy_document.task.json
}
