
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

# Availability Zones used for subnet placement.
#
# This variable is explicitly populated for offline planning and
# demonstration purposes, where AWS API access is unavailable.
#
# In a production environment, Availability Zones should be
# discovered dynamically using the AWS provider:
#
# data "aws_availability_zones" "available" {
#   state = "available"
# }
#
# This ensures Terraform uses Availability Zones actually available
# to the AWS account in the selected region.
variable "aws_availability_zones" {
  description = "AWS availability zones in which to deploy the infrastructure"
  type        = list(string)
  default     = ["us-east-2a", "us-east-2b"]

  validation {
    condition = (
      length(var.aws_availability_zones) >= 2 &&
      length(distinct(var.aws_availability_zones)) == length(var.aws_availability_zones)
    )

    error_message = "At least two unique Availability Zones must be provided."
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

# AMI Configuration
#
# The AMI ID is supplied as an input variable to support offline
# Terraform planning without requiring access to AWS Systems Manager.
#
# The default value is illustrative and is intended for offline
# planning only. It has not been verified against AWS.
#
# In a production environment, the latest compatible Amazon Linux AMI
# should be retrieved dynamically using AWS Systems Manager Parameter Store:
#
# data "aws_ssm_parameter" "ami" {
#   name = "/aws/service/ami-amazon-linux-latest/al2023-ami-kernel-default-x86_64"
# }
variable "ami_id" {
  description = "AMI ID used for EC2 instances"
  type        = string

  validation {
    condition     = can(regex("^ami-[0-9a-f]{8,17}$", var.ami_id))
    error_message = "The AMI ID must be a validly formatted AWS AMI identifier."
  }
}
