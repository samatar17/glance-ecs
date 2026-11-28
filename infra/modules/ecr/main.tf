resource "aws_ecr_repository" "main" {
  #checkov:skip=CKV_AWS_136:Preserve existing AES256 encrypted repository and images.
  name                 = "glance-ecs"
  image_tag_mutability = "IMMUTABLE"

  encryption_configuration {
    encryption_type = "AES256"
  }

  image_scanning_configuration {
    scan_on_push = true
  }

  tags = {
    Name = "glance-ecs"
  }
}
