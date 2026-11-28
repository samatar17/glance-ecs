data "aws_caller_identity" "alb_logs" {}

resource "aws_s3_bucket" "alb_access" {
  #checkov:skip=CKV_AWS_144:Cross-region replication deferred for cost control.
  #checkov:skip=CKV_AWS_145:ALB access logging requires SSE-S3 encryption.
  #checkov:skip=CKV_AWS_18:Additional bucket access logging deferred.
  #checkov:skip=CKV2_AWS_62:Event notifications deferred for this learning environment.
  bucket_prefix = "glance-alb-access-"
}

resource "aws_s3_bucket_public_access_block" "alb_access" {
  bucket                  = aws_s3_bucket.alb_access.id
  block_public_acls       = true
  block_public_policy     = true
  ignore_public_acls      = true
  restrict_public_buckets = true
}

resource "aws_s3_bucket_ownership_controls" "alb_access" {
  bucket = aws_s3_bucket.alb_access.id
  rule {
    object_ownership = "BucketOwnerEnforced"
  }
}

resource "aws_s3_bucket_server_side_encryption_configuration" "alb_access" {
  bucket = aws_s3_bucket.alb_access.id
  rule {
    apply_server_side_encryption_by_default {
      # ALB access logging requires SSE-S3, not SSE-KMS.
      sse_algorithm = "AES256"
    }
  }
}

resource "aws_s3_bucket_versioning" "alb_access" {
  bucket = aws_s3_bucket.alb_access.id
  versioning_configuration {
    status = "Enabled"
  }
}

resource "aws_s3_bucket_lifecycle_configuration" "alb_access" {
  bucket     = aws_s3_bucket.alb_access.id
  depends_on = [aws_s3_bucket_versioning.alb_access]
  rule {
    id     = "expire-access-logs"
    status = "Enabled"
    filter {}
    expiration {
      days = 365
    }
    noncurrent_version_expiration {
      noncurrent_days = 30
    }
    abort_incomplete_multipart_upload {
      days_after_initiation = 7
    }
  }
}

resource "aws_s3_bucket_policy" "alb_access" {
  bucket = aws_s3_bucket.alb_access.id
  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Sid       = "AllowALBLogDelivery"
        Effect    = "Allow"
        Principal = { Service = "logdelivery.elasticloadbalancing.amazonaws.com" }
        Action    = "s3:PutObject"
        Resource  = "${aws_s3_bucket.alb_access.arn}/alb/AWSLogs/${data.aws_caller_identity.alb_logs.account_id}/*"
      },
      {
        Sid       = "DenyInsecureTransport"
        Effect    = "Deny"
        Principal = "*"
        Action    = "s3:*"
        Resource  = [aws_s3_bucket.alb_access.arn, "${aws_s3_bucket.alb_access.arn}/*"]
        Condition = {
          Bool = { "aws:SecureTransport" = "false" }
        }
      }
    ]
  })
}
