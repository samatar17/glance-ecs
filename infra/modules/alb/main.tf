variable "vpc_id" {
  type = string
}

variable "public_subnet_ids" {
  type = list(string)
}

variable "alb_security_group_id" {
  type = string
}

resource "aws_lb" "main" {
  #checkov:skip=CKV2_AWS_28:WAF deferred for the low-cost learning environment.
  name                       = "glance-ecs-alb"
  internal                   = false
  load_balancer_type         = "application"
  security_groups            = [var.alb_security_group_id]
  subnets                    = var.public_subnet_ids
  drop_invalid_header_fields = true
  enable_deletion_protection = true

  access_logs {
    bucket  = aws_s3_bucket.alb_access.bucket
    enabled = true
    prefix  = "alb"
  }

  depends_on = [aws_s3_bucket_policy.alb_access, aws_s3_bucket_public_access_block.alb_access, aws_s3_bucket_server_side_encryption_configuration.alb_access]

  tags = {
    Name = "glance-ecs-alb"
  }
}

resource "aws_lb_target_group" "main" {
  name        = "glance-ecs-tg"
  port        = 8080
  protocol    = "HTTP"
  target_type = "ip"
  vpc_id      = var.vpc_id

  health_check {
    path                = "/health"
    protocol            = "HTTP"
    healthy_threshold   = 2
    unhealthy_threshold = 3
    interval            = 30
    timeout             = 5
    matcher             = "200"
  }
}

resource "aws_lb_listener" "http" {
  load_balancer_arn = aws_lb.main.arn
  port              = 80
  protocol          = "HTTP"

  default_action {
    type = "redirect"

    redirect {
      port        = "443"
      protocol    = "HTTPS"
      status_code = "HTTP_301"
    }
  }
}