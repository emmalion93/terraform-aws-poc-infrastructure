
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

variable "aws_availability_zones" {
  description = "AWS availability zones in which to deploy the infrastructure"
  type        = list(string)
  default     = ["us-east-2a", "us-east-2b"]
}

# --------------------------------------------------
# EC2 Configuration
# --------------------------------------------------

variable "instance_type" {
  description = "EC2 instance type for both virtual machines"
  type        = string
  default     = "t3.micro"
}

variable "ami_id" {
  description = "AMI ID used for EC2 instances"
  type        = string

  validation {
    condition     = can(regex("^ami-[0-9a-f]{8,17}$", var.ami_id))
    error_message = "The AMI ID must be a validly formatted AWS AMI identifier."
  }
}
