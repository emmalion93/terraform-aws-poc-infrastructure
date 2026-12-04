
# --------------------------------------------------
# General Configuration
# --------------------------------------------------

aws_region = "us-east-2"

project_name = "poc-infrastructure"
environment  = "dev"

tags = {
  Owner      = "Infrastructure"
  CostCentre = "Development"
}

# --------------------------------------------------
# Network Configuration
# --------------------------------------------------

vpc_cidr = "10.0.0.0/16"

public_subnet_cidrs = [
  "10.0.1.0/24",
  "10.0.2.0/24"
]

private_subnet_cidrs = [
  "10.0.11.0/24",
  "10.0.12.0/24"
]

aws_availability_zones = ["us-east-2a", "us-east-2b"]

# --------------------------------------------------
# EC2 Configuration
# --------------------------------------------------

instance_type = "t3.micro"
ami_id        = "ami-0123456789abcdef0"