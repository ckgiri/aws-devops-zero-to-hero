output "vpc_id" {
  description = "ID of the VPC."
  value       = aws_vpc.main.id
}

output "public_subnet_ids" {
  description = "IDs of the public subnets."
  value       = aws_subnet.public[*].id
}

output "private_subnet_ids" {
  description = "IDs of the private subnets."
  value       = aws_subnet.private[*].id
}

output "website_url" {
  description = "URL of the web server."
  value       = "http://${aws_instance.web.public_dns}"
}

output "session_manager_command" {
  description = "Open a shell on the web server without SSH."
  value       = "aws ssm start-session --target ${aws_instance.web.id}"
}
