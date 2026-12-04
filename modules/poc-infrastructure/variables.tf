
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

# --------------------------------------------------
# Network Configuration
# --------------------------------------------------

variable "vpc_cidr" {
  description = "CIDR block for the VPC"
  type        = string
  default     = "10.0.0.0/16"
}

variable "public_subnet_cidrs" {
  description = "CIDR blocks for public subnets"
  type        = list(string)
  default     = ["10.0.1.0/24", "10.0.2.0/24"]

  validation {
    condition = length(var.public_subnet_cidrs) >= 2

    error_message = "At least two public subnet CIDRs must be provided."
  }
}

variable "private_subnet_cidrs" {
  description = "CIDR blocks for private subnets"
  type        = list(string)
  default     = ["10.0.11.0/24", "10.0.12.0/24"]

  validation {
    condition = length(var.private_subnet_cidrs) >= 2

    error_message = "At least two private subnet CIDRs must be provided, and the number of private and public subnet CIDRs must match."
  }
}

# --------------------------------------------------
# EC2 Configuration
# --------------------------------------------------

variable "instance_type" {
  description = "EC2 instance type used for both virtual machines"
  type        = string
  default     = "t3.micro"
}
