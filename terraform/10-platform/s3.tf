# Media buckets: uploads (raw takes in) and renders (finished reels out).
# Same hardening as the state bucket (ADR-002), minus versioning: media is
# disposable, the source of truth stays on the Mac until the reel is published.

resource "aws_s3_bucket" "media" {
  for_each = var.media_buckets

  bucket = "cloud-platform-lab-${each.key}-${var.lab_account_id}"
}

resource "aws_s3_bucket_server_side_encryption_configuration" "media" {
  for_each = aws_s3_bucket.media

  bucket = each.value.id

  rule {
    apply_server_side_encryption_by_default {
      sse_algorithm = "AES256"
    }
  }
}

resource "aws_s3_bucket_public_access_block" "media" {
  for_each = aws_s3_bucket.media

  bucket                  = each.value.id
  block_public_acls       = true
  block_public_policy     = true
  ignore_public_acls      = true
  restrict_public_buckets = true
}

resource "aws_s3_bucket_ownership_controls" "media" {
  for_each = aws_s3_bucket.media

  bucket = each.value.id

  rule {
    object_ownership = "BucketOwnerEnforced"
  }
}

# Objects expire on their own: no forgotten 500 MB takes piling up
resource "aws_s3_bucket_lifecycle_configuration" "media" {
  for_each = aws_s3_bucket.media

  bucket = each.value.id

  rule {
    id     = "expire-after-${var.media_buckets[each.key]}-days"
    status = "Enabled"

    filter {}

    expiration {
      days = var.media_buckets[each.key]
    }

    abort_incomplete_multipart_upload {
      days_after_initiation = 1
    }
  }
}

data "aws_iam_policy_document" "media_tls_only" {
  for_each = aws_s3_bucket.media

  statement {
    sid       = "DenyInsecureTransport"
    effect    = "Deny"
    actions   = ["s3:*"]
    resources = [each.value.arn, "${each.value.arn}/*"]

    principals {
      type        = "*"
      identifiers = ["*"]
    }

    condition {
      test     = "Bool"
      variable = "aws:SecureTransport"
      values   = ["false"]
    }
  }
}

resource "aws_s3_bucket_policy" "media" {
  for_each = aws_s3_bucket.media

  bucket = each.value.id
  policy = data.aws_iam_policy_document.media_tls_only[each.key].json

  depends_on = [aws_s3_bucket_public_access_block.media]
}
