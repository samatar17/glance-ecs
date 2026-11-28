resource "aws_ecr_repository" "main" {
  name                 = "glance-ecs"
  image_tag_mutability = "IMMUTABLE"

  encryption_configuration {
    encryption_type = "KMS"
  }

  image_scanning_configuration {
    scan_on_push = true
  }

  tags = {
    Name = "glance-ecs"
  }
}