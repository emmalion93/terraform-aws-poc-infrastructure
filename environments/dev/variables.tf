
# --------------------------------------------------
# General Configuration
# --------------------------------------------------

variable "aws_region" {
  description = "AWS region in which to deploy the infrastructure"
  type        = string
  default     = "us-east-2"
}

variable "project_name" {
  description = "Name used to identify resources"
  type        = string
  default     = "poc-infrastructure"
}

variable "environment" {
  description = "Deployment environment"
  type        = string
  default     = "poc"
}

variable "tags" {
  description = "Additional resource tags"
  type        = map(string)
  default     = {}
}

# --------------------------------------------------
# Network Configuration
# --------------------------------------------------

variable "vpc_cidr" {
  description = "CIDR block for the VPC"
  type        = string
}

variable "public_subnet_cidrs" {
  description = "CIDR blocks for public subnets"
  type        = list(string)
}

variable "private_subnet_cidrs" {
  description = "CIDR blocks for private subnets"
  type        = list(string)
}

# --------------------------------------------------
# EC2 Configuration
# --------------------------------------------------

variable "instance_type" {
  description = "EC2 instance type for both virtual machines"
  type        = string
  default     = "t3.micro"
}
