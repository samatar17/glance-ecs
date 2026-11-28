variable "aws_region" {
  description = "AWS region"
  type        = string
  default     = "eu-north-1"
}

variable "project_name" {
  description = "Project name"
  type        = string
  default     = "glance-ecs"
}

variable "domain_name" {
  description = "Application domain"
  type        = string
  default     = "tm.samatar.co.uk"
}

variable "image_tag" {
  description = "Docker image tag"
  type        = string
}