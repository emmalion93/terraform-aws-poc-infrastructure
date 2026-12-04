
# --------------------------------------------------
# AWS Provider Configuration
# --------------------------------------------------

provider "aws" {
  region = var.aws_region

  default_tags {
    tags = merge(
      var.tags,
      {
        Project     = var.project_name
        Environment = var.environment
        ManagedBy   = "Terraform"
      }
    )
  }
}

# --------------------------------------------------
# Infrastructure Module
# --------------------------------------------------

module "dev" {
  source = "../../modules/poc-infrastructure"

  # Project configuration
  project_name = var.project_name
  environment  = var.environment

  # AWS configuration
  aws_region             = var.aws_region

  # Network configuration
  vpc_cidr             = var.vpc_cidr
  public_subnet_cidrs  = var.public_subnet_cidrs
  private_subnet_cidrs = var.private_subnet_cidrs

  # EC2 configuration
  instance_type = var.instance_type
}
