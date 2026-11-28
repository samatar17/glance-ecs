variable "vpc_id" {
  type = string
}

resource "aws_security_group" "alb" {
  #checkov:skip=CKV_AWS_260:Public HTTP is required exclusively for HTTPS redirection.
  #checkov:skip=CKV2_AWS_5:Security group is referenced by the ALB module.
  name        = "glance-alb-sg"
  description = "Public HTTP and HTTPS access"
  vpc_id      = var.vpc_id

  ingress {
    description = "HTTP to HTTPS redirect"
    from_port   = 80
    to_port     = 80
    protocol    = "tcp"
    cidr_blocks = ["0.0.0.0/0"]
  }

  ingress {
    description = "Public HTTPS"
    from_port   = 443
    to_port     = 443
    protocol    = "tcp"
    cidr_blocks = ["0.0.0.0/0"]
  }

  egress {
    description = "Glance application and health checks"
    from_port   = 8080
    to_port     = 8080
    protocol    = "tcp"
    cidr_blocks = ["10.0.10.0/24", "10.0.11.0/24"]
  }
}

resource "aws_security_group" "ecs" {
  #checkov:skip=CKV2_AWS_5:Security group is referenced by the ECS service module.
  name        = "glance-ecs-sg"
  description = "Glance ECS application security"
  vpc_id      = var.vpc_id

  ingress {
    description     = "Application traffic from ALB"
    from_port       = 8080
    to_port         = 8080
    protocol        = "tcp"
    security_groups = [aws_security_group.alb.id]
  }

  egress {
    description = "HTTPS outbound connections"
    from_port   = 443
    to_port     = 443
    protocol    = "tcp"
    cidr_blocks = ["0.0.0.0/0"]
  }

  egress {
    description = "HTTP outbound connections"
    from_port   = 80
    to_port     = 80
    protocol    = "tcp"
    cidr_blocks = ["0.0.0.0/0"]
  }
}
