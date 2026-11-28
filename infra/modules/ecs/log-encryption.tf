data "aws_caller_identity" "logs" {}
data "aws_partition" "logs" {}

resource "aws_kms_key" "logs" {
  description             = "Encrypt Glance ECS application logs"
  enable_key_rotation     = true
  deletion_window_in_days = 30

  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Sid       = "EnableAccountIAMPolicies"
        Effect    = "Allow"
        Principal = { AWS = "arn:${data.aws_partition.logs.partition}:iam::${data.aws_caller_identity.logs.account_id}:root" }
        Action    = "kms:*"
        Resource  = "*"
      },
      {
        Sid       = "AllowCloudWatchLogsForGlance"
        Effect    = "Allow"
        Principal = { Service = "logs.${var.aws_region}.${data.aws_partition.logs.dns_suffix}" }
        Action    = ["kms:Encrypt*", "kms:Decrypt*", "kms:ReEncrypt*", "kms:GenerateDataKey*", "kms:Describe*"]
        Resource  = "*"
        Condition = {
          ArnEquals = {
            "kms:EncryptionContext:aws:logs:arn" = "arn:${data.aws_partition.logs.partition}:logs:${var.aws_region}:${data.aws_caller_identity.logs.account_id}:log-group:/ecs/glance"
          }
        }
      }
    ]
  })
}
