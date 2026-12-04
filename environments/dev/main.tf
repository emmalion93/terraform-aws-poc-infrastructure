
# --------------------------------------------------
# AWS Provider Configuration
# --------------------------------------------------

provider "aws" {
  region = var.aws_region

  # Mock credentials and validation settings are used exclusively
  # for offline Terraform planning because AWS account access
  # is unavailable for this proof of concept.
  #
  # These settings must be removed before deploying to AWS.
  access_key = "mock_access_key"
  secret_key = "mock_secret_key"

  skip_credentials_validation = true
  skip_metadata_api_check     = true
  skip_requesting_account_id  = true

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
  aws_availability_zones = var.aws_availability_zones

  # Network configuration
  vpc_cidr             = var.vpc_cidr
  public_subnet_cidrs  = var.public_subnet_cidrs
  private_subnet_cidrs = var.private_subnet_cidrs

  # EC2 configuration
  instance_type = var.instance_type
  ami_id        = var.ami_id
}
