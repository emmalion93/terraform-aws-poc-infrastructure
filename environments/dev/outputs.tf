
# --------------------------------------------------
# VPC Outputs
# --------------------------------------------------

output "vpc_id" {
  description = "Development VPC ID"
  value       = module.dev.vpc_id
}

output "vpc_cidr" {
  description = "Development VPC CIDR block"
  value       = module.dev.vpc_cidr
}

# --------------------------------------------------
# Subnet Outputs
# --------------------------------------------------

output "public_subnet_ids" {
  description = "Development public subnet IDs"
  value       = module.dev.public_subnet_ids
}

output "private_subnet_ids" {
  description = "Development private subnet IDs"
  value       = module.dev.private_subnet_ids
}

# --------------------------------------------------
# EC2 Outputs
# --------------------------------------------------

output "public_instance_id" {
  description = "Public EC2 instance ID"
  value       = module.dev.public_instance_id
}

output "private_instance_id" {
  description = "Private EC2 instance ID"
  value       = module.dev.private_instance_id
}

# --------------------------------------------------
# Load Balancer Outputs
# --------------------------------------------------

output "load_balancer_dns" {
  description = "Application Load Balancer DNS name"
  value       = module.dev.load_balancer_dns
}

output "load_balancer_arn" {
  description = "Application Load Balancer ARN"
  value       = module.dev.load_balancer_arn
}

# --------------------------------------------------
# S3 Outputs
# --------------------------------------------------

output "assets_bucket_name" {
  description = "S3 assets bucket name"
  value       = module.dev.assets_bucket_name
}

# --------------------------------------------------
# Networking Outputs
# --------------------------------------------------

output "nat_gateway_id" {
  description = "NAT Gateway ID"
  value       = module.dev.nat_gateway_id
}

output "s3_vpc_endpoint_id" {
  description = "S3 Gateway VPC endpoint ID"
  value       = module.dev.s3_vpc_endpoint_id
}
