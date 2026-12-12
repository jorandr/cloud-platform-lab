locals {
  # GitHub's sub claim carries immutable IDs: owner@owner_id/repo@repo_id.
  # A deleted-and-recreated repo with the same name gets a new ID, so it can't
  # inherit this trust (repojacking).
  github_repo = "jorandr@74513985/cloud-platform-lab@1479511163"
}

# Tells AWS to trust tokens signed by GitHub Actions.
# No thumbprint: AWS validates GitHub's certificate against its own CA store.
resource "aws_iam_openid_connect_provider" "github" {
  url            = "https://token.actions.githubusercontent.com"
  client_id_list = ["sts.amazonaws.com"]
}

# WHO may assume the role: only this repo, from main or from a pull request.
# Never use a wildcard like "repo:*" here: any repo on GitHub could assume it (ADR-003).
data "aws_iam_policy_document" "github_trust" {
  statement {
    actions = ["sts:AssumeRoleWithWebIdentity"]

    principals {
      type        = "Federated"
      identifiers = [aws_iam_openid_connect_provider.github.arn]
    }

    condition {
      test     = "StringEquals"
      variable = "token.actions.githubusercontent.com:aud"
      values   = ["sts.amazonaws.com"]
    }

    condition {
      test     = "StringEquals"
      variable = "token.actions.githubusercontent.com:sub"
      values = [
        "repo:${local.github_repo}:ref:refs/heads/main",
        "repo:${local.github_repo}:pull_request",
      ]
    }
  }
}

resource "aws_iam_role" "github_plan" {
  name                 = "github-actions-plan"
  description          = "Assumed by GitHub Actions via OIDC to run terraform plan"
  assume_role_policy   = data.aws_iam_policy_document.github_trust.json
  max_session_duration = 3600
}

locals {
  # Buckets created by 10-platform (names fixed there: cloud-platform-lab-<name>-<account>)
  platform_bucket_arns = [for b in ["uploads", "renders"] : "arn:aws:s3:::cloud-platform-lab-${b}-${var.lab_account_id}"]
}

# WHAT the role may do: just enough for `terraform plan` on the lab's layers.
# Grows by hand as new layers arrive (no AWS-managed ReadOnlyAccess).
data "aws_iam_policy_document" "github_plan" {
  statement {
    sid       = "ReadStateBucketConfig"
    actions   = ["s3:GetBucket*", "s3:GetLifecycleConfiguration", "s3:GetEncryptionConfiguration", "s3:GetAccelerateConfiguration", "s3:GetReplicationConfiguration", "s3:ListBucket"]
    resources = [aws_s3_bucket.state.arn]
  }

  # plan takes the lock too, so it must be able to write and delete the .tflock
  statement {
    sid       = "ReadWriteStateAndLock"
    actions   = ["s3:GetObject", "s3:PutObject", "s3:DeleteObject"]
    resources = ["${aws_s3_bucket.state.arn}/*"]
  }

  statement {
    sid     = "ReadOwnIamResources"
    actions = ["iam:GetOpenIDConnectProvider", "iam:GetRole", "iam:GetRolePolicy", "iam:ListRolePolicies", "iam:ListAttachedRolePolicies"]
    resources = [
      aws_iam_openid_connect_provider.github.arn,
      aws_iam_role.github_plan.arn,
    ]
  }

  # 10-platform. EC2 Describe* calls don't support resource-level permissions,
  # so "*" is the narrowest possible scope; they are read-only.
  statement {
    sid       = "ReadPlatformNetwork"
    actions   = ["ec2:Describe*"]
    resources = ["*"]
  }

  statement {
    sid       = "ReadPlatformEcr"
    actions   = ["ecr:DescribeRepositories", "ecr:GetLifecyclePolicy", "ecr:GetRepositoryPolicy", "ecr:ListTagsForResource"]
    resources = ["arn:aws:ecr:${var.region}:${var.lab_account_id}:repository/render"]
  }

  statement {
    sid       = "ReadPlatformBucketConfig"
    actions   = ["s3:GetBucket*", "s3:GetLifecycleConfiguration", "s3:GetEncryptionConfiguration", "s3:GetAccelerateConfiguration", "s3:GetReplicationConfiguration", "s3:ListBucket"]
    resources = local.platform_bucket_arns
  }

  # 20-render. ecs:DescribeTaskDefinition has no resource-level permissions,
  # so the ECS reads go on "*"; they are read-only.
  statement {
    sid       = "ReadRenderEcs"
    actions   = ["ecs:DescribeClusters", "ecs:DescribeTaskDefinition", "ecs:ListTagsForResource"]
    resources = ["*"]
  }

  statement {
    sid       = "ReadRenderLogs"
    actions   = ["logs:DescribeLogGroups", "logs:ListTagsForResource", "logs:ListTagsLogGroup"]
    resources = ["arn:aws:logs:${var.region}:${var.lab_account_id}:log-group:*"]
  }

  statement {
    sid       = "ReadRenderRoles"
    actions   = ["iam:GetRole", "iam:GetRolePolicy", "iam:ListRolePolicies", "iam:ListAttachedRolePolicies"]
    resources = ["arn:aws:iam::${var.lab_account_id}:role/render-*"]
  }
}

resource "aws_iam_role_policy" "github_plan" {
  name   = "terraform-plan"
  role   = aws_iam_role.github_plan.id
  policy = data.aws_iam_policy_document.github_plan.json
}
