output "vpc_id" {
  description = "VPC ID"
  value       = aws_vpc.main.id
}

output "public_subnet_ids" {
  description = "Public subnet IDs"
  value       = aws_subnet.public[*].id
}
output "private_subnet_ids" {
  description = "Private ECS subnet IDs with NAT routing"
  value       = aws_subnet.private[*].id
  depends_on  = [aws_route_table_association.private]
}
