
output "certificate_arn" {
  description = "Validated ACM certificate ARN"
  value       = aws_acm_certificate_validation.main.certificate_arn
}

output "name_servers" {
  description = "Route 53 nameservers"
  value       = aws_route53_zone.main.name_servers
}

output "domain_name" {
  description = "Application domain"
  value       = var.domain_name
}