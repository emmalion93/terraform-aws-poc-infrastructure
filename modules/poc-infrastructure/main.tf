
# --------------------------------------------------
# Data Sources and Local Variables
# --------------------------------------------------

data "aws_availability_zones" "available" {
  state = "available"
}

# Retrieve the latest Amazon Linux 2023 AMI for the selected region.
# This avoids hardcoding AMI IDs, which differ between regions.
data "aws_ssm_parameter" "ami" {
  name = "/aws/service/ami-amazon-linux-latest/al2023-ami-kernel-default-x86_64"
}

locals {
  az_count = length(var.public_subnet_cidrs)

  aws_availability_zones = slice(
    data.aws_availability_zones.available.names,
    0,
    local.az_count
  )

  name_prefix = "${var.project_name}-${var.environment}"
}

# --------------------------------------------------
# VPC and Networking
# --------------------------------------------------

resource "aws_vpc" "main" {
  cidr_block           = var.vpc_cidr
  enable_dns_support   = true
  enable_dns_hostnames = true

  lifecycle {
    precondition {
      condition = (
        length(var.public_subnet_cidrs) ==
        length(var.private_subnet_cidrs)
      )

      error_message = "The number of public and private subnet CIDRs must match."
    }
  }

  tags = {
    Name = "${local.name_prefix}-vpc"
  }
}

resource "aws_internet_gateway" "igw" {
  vpc_id = aws_vpc.main.id

  tags = {
    Name = "${local.name_prefix}-igw"
  }
}

# Public instances receive public IP addresses automatically.
# Internet access is provided through the Internet Gateway.
resource "aws_subnet" "public" {
  count = length(local.aws_availability_zones)

  vpc_id                  = aws_vpc.main.id
  cidr_block              = var.public_subnet_cidrs[count.index]
  availability_zone       = local.aws_availability_zones[count.index]
  map_public_ip_on_launch = true

  tags = {
    Name = "${local.name_prefix}-public-${count.index + 1}"
    Type = "Public"
  }
}

# Private instances do not receive public IP addresses.
# Outbound internet access is provided through the NAT Gateway.
resource "aws_subnet" "private" {
  count = length(local.aws_availability_zones)

  vpc_id            = aws_vpc.main.id
  cidr_block        = var.private_subnet_cidrs[count.index]
  availability_zone = local.aws_availability_zones[count.index]

  tags = {
    Name = "${local.name_prefix}-private-${count.index + 1}"
    Type = "Private"
  }
}

resource "aws_route_table" "public" {
  vpc_id = aws_vpc.main.id

  route {
    cidr_block = "0.0.0.0/0"
    gateway_id = aws_internet_gateway.igw.id
  }

  tags = {
    Name = "${local.name_prefix}-public-rt"
  }
}

resource "aws_route_table_association" "public" {
  count = length(local.aws_availability_zones)

  subnet_id      = aws_subnet.public[count.index].id
  route_table_id = aws_route_table.public.id
}

resource "aws_eip" "nat" {
  domain = "vpc"

  tags = {
    Name = "${local.name_prefix}-nat-eip"
  }
}

# A single NAT Gateway is used to reduce development environment costs.
# Production environments should consider one NAT Gateway per availability zone
# to improve availability and avoid cross-availability zone traffic.
resource "aws_nat_gateway" "nat" {
  allocation_id = aws_eip.nat.id
  subnet_id     = aws_subnet.public[0].id

  depends_on = [
    aws_internet_gateway.igw
  ]

  tags = {
    Name = "${local.name_prefix}-nat"
  }
}

resource "aws_route_table" "private" {
  vpc_id = aws_vpc.main.id

  route {
    cidr_block     = "0.0.0.0/0"
    nat_gateway_id = aws_nat_gateway.nat.id
  }

  tags = {
    Name = "${local.name_prefix}-private-rt"
  }
}

resource "aws_route_table_association" "private" {
  count = length(local.aws_availability_zones)

  subnet_id      = aws_subnet.private[count.index].id
  route_table_id = aws_route_table.private.id
}

# --------------------------------------------------
# Security Groups
# --------------------------------------------------

# ALB security group
# Allows HTTP traffic from the internet.
resource "aws_security_group" "alb" {
  name        = "${local.name_prefix}-alb-sg"
  description = "Allow HTTP traffic to the load balancer"
  vpc_id      = aws_vpc.main.id

  ingress {
    description = "HTTP from internet"
    from_port   = 80
    to_port     = 80
    protocol    = "tcp"
    cidr_blocks = ["0.0.0.0/0"]
  }

  egress {
    from_port   = 0
    to_port     = 0
    protocol    = "-1"
    cidr_blocks = ["0.0.0.0/0"]
  }

  tags = {
    Name = "${local.name_prefix}-alb-sg"
  }
}

# Public EC2 security group
# Application traffic is permitted only from the ALB.
resource "aws_security_group" "public_ec2" {
  name        = "${local.name_prefix}-public-ec2-sg"
  description = "Allow HTTP traffic from the Application Load Balancer"
  vpc_id      = aws_vpc.main.id

  ingress {
    description     = "HTTP from ALB"
    from_port       = 80
    to_port         = 80
    protocol        = "tcp"
    security_groups = [aws_security_group.alb.id]
  }

  # Allow outbound traffic for operating system updates,
  # AWS Systems Manager communication and application dependencies.
  egress {
    from_port   = 0
    to_port     = 0
    protocol    = "-1"
    cidr_blocks = ["0.0.0.0/0"]
  }

  tags = {
    Name = "${local.name_prefix}-public-ec2-sg"
  }
}

# Private EC2 security group
# Allows application traffic from the public EC2 instance
# over the VPC's private network.
# Access is restricted to instances associated with the
# public EC2 security group.
# This represents the intended public-to-private application
# communication shown in the architecture diagram.resource "aws_security_group" "private_ec2" {
resource "aws_security_group" "private_ec2" {
  name        = "${local.name_prefix}-private-ec2-sg"
  description = "Allow application traffic from public EC2"
  vpc_id      = aws_vpc.main.id

  ingress {
    description     = "Allow application traffic from the public EC2 instance"
    from_port       = 80
    to_port         = 80
    protocol        = "tcp"
    security_groups = [aws_security_group.public_ec2.id]
  }

  # Allow outbound traffic for operating system updates,
  # AWS Systems Manager communication and application dependencies.
  egress {
    from_port   = 0
    to_port     = 0
    protocol    = "-1"
    cidr_blocks = ["0.0.0.0/0"]
  }

  tags = {
    Name = "${local.name_prefix}-private-ec2-sg"
  }
}

# --------------------------------------------------
# EC2 Instances
# --------------------------------------------------

resource "aws_instance" "public" {
  ami                    = data.aws_ssm_parameter.ami.value
  instance_type          = var.instance_type
  subnet_id              = aws_subnet.public[0].id
  vpc_security_group_ids = [aws_security_group.public_ec2.id]

  associate_public_ip_address = true

  iam_instance_profile = aws_iam_instance_profile.public_ec2.name

  metadata_options {
    http_endpoint = "enabled"
    http_tokens   = "required"
  }

  # Install Nginx to provide a basic HTTP endpoint.
  # This allows the Application Load Balancer to forward
  # traffic to the public EC2 instance for connectivity testing.
  user_data = <<-EOF
    #!/bin/bash

    dnf install -y nginx

    systemctl enable nginx
    systemctl start nginx

    cat > /usr/share/nginx/html/index.html <<'HTML'
    <html>
      <head>
        <title>AWS POC Environment</title>
      </head>
      <body>
        <h1>AWS POC Environment</h1>
        <p>Public EC2 instance is running successfully.</p>
      </body>
    </html>
    HTML
  EOF

  tags = {
    Name = "${local.name_prefix}-public-vm"
    Type = "Public"
  }
}

resource "aws_instance" "private" {
  ami                    = data.aws_ssm_parameter.ami.value
  instance_type          = var.instance_type
  subnet_id              = aws_subnet.private[0].id
  vpc_security_group_ids = [aws_security_group.private_ec2.id]

  associate_public_ip_address = false

  iam_instance_profile = aws_iam_instance_profile.private_ec2.name

  metadata_options {
    http_endpoint = "enabled"
    http_tokens   = "required"
  }

  tags = {
    Name = "${local.name_prefix}-private-vm"
    Type = "Private"
  }
}

# --------------------------------------------------
# IAM Roles and Permissions
# --------------------------------------------------

# Public EC2 IAM Role
# Allows the public EC2 instance to interact with AWS Systems Manager.
resource "aws_iam_role" "public_ec2" {
  name = "${local.name_prefix}-public-ec2-role"

  assume_role_policy = jsonencode({
    Version = "2012-10-17"

    Statement = [{
      Effect = "Allow"

      Principal = {
        Service = "ec2.amazonaws.com"
      }

      Action = "sts:AssumeRole"
    }]
  })

  tags = {
    Name = "${local.name_prefix}-public-ec2-role"
  }
}

# Attach AWS-managed SSM permissions to the public EC2 role.
resource "aws_iam_role_policy_attachment" "public_ec2_ssm" {
  role = aws_iam_role.public_ec2.name

  policy_arn = "arn:aws:iam::aws:policy/AmazonSSMManagedInstanceCore"
}

resource "aws_iam_instance_profile" "public_ec2" {
  name = "${local.name_prefix}-public-ec2-profile"
  role = aws_iam_role.public_ec2.name
}

# Private EC2 IAM Role
# Allows the private EC2 instance to interact with AWS Systems Manager.
resource "aws_iam_role" "private_ec2" {
  name = "${local.name_prefix}-private-ec2-role"

  assume_role_policy = jsonencode({
    Version = "2012-10-17"

    Statement = [{
      Effect = "Allow"

      Principal = {
        Service = "ec2.amazonaws.com"
      }

      Action = "sts:AssumeRole"
    }]
  })

  tags = {
    Name = "${local.name_prefix}-private-ec2-role"
  }
}

# Attach AWS-managed SSM permissions to the private EC2 role.
resource "aws_iam_role_policy_attachment" "private_ec2_ssm" {
  role = aws_iam_role.private_ec2.name

  policy_arn = "arn:aws:iam::aws:policy/AmazonSSMManagedInstanceCore"
}

resource "aws_iam_instance_profile" "private_ec2" {
  name = "${local.name_prefix}-private-ec2-profile"
  role = aws_iam_role.private_ec2.name
}

resource "aws_iam_role_policy" "s3_access" {
  name = "${local.name_prefix}-s3-access"
  role = aws_iam_role.private_ec2.id

  policy = jsonencode({
    Version = "2012-10-17"

    Statement = [
      {
        Effect = "Allow"

        Action = [
          "s3:ListBucket"
        ]

        Resource = [
          aws_s3_bucket.assets.arn
        ]
      },
      {
        Effect = "Allow"

        Action = [
          "s3:GetObject",
          "s3:PutObject",
          "s3:DeleteObject"
        ]

        Resource = [
          "${aws_s3_bucket.assets.arn}/*"
        ]
      }
    ]
  })
}

# --------------------------------------------------
# Application Load Balancer
# --------------------------------------------------

resource "aws_lb" "main" {
  name               = "${local.name_prefix}-alb"
  internal           = false
  load_balancer_type = "application"

  security_groups = [
    aws_security_group.alb.id
  ]

  subnets = aws_subnet.public[*].id

  tags = {
    Name = "${local.name_prefix}-alb"
  }
}

resource "aws_lb_target_group" "public" {
  name        = "${local.name_prefix}-tg"
  port        = 80
  protocol    = "HTTP"
  target_type = "instance"
  vpc_id      = aws_vpc.main.id

  health_check {
    enabled             = true
    path                = "/"
    protocol            = "HTTP"
    matcher             = "200"
    interval            = 30
    healthy_threshold   = 2
    unhealthy_threshold = 2
  }

  tags = {
    Name = "${local.name_prefix}-tg"
  }
}

resource "aws_lb_target_group_attachment" "public" {
  target_group_arn = aws_lb_target_group.public.arn
  target_id        = aws_instance.public.id
  port             = 80
}

resource "aws_lb_listener" "http" {
  load_balancer_arn = aws_lb.main.arn
  port              = 80
  protocol          = "HTTP"

  default_action {
    type             = "forward"
    target_group_arn = aws_lb_target_group.public.arn
  }

  tags = {
    Name = "${local.name_prefix}-http-listener"
  }
}

# --------------------------------------------------
# S3 Storage
# --------------------------------------------------

# Generate a random suffix to ensure bucket name uniqueness.
resource "random_id" "bucket_suffix" {
  byte_length = 4
}

# Create an S3 bucket for project assets.
resource "aws_s3_bucket" "assets" {
  bucket = "${local.name_prefix}-assets-${random_id.bucket_suffix.hex}"

  tags = {
    Name = "${local.name_prefix}-assets"
    Type = "Object Storage"
  }
}

resource "aws_s3_bucket_public_access_block" "assets" {
  bucket = aws_s3_bucket.assets.id

  block_public_acls       = true
  block_public_policy     = true
  ignore_public_acls      = true
  restrict_public_buckets = true
}

resource "aws_s3_bucket_versioning" "assets" {
  bucket = aws_s3_bucket.assets.id

  versioning_configuration {
    status = "Enabled"
  }
}


resource "aws_s3_bucket_server_side_encryption_configuration" "assets" {
  bucket = aws_s3_bucket.assets.id

  rule {
    apply_server_side_encryption_by_default {
      sse_algorithm = "AES256"
    }
  }
}

# --------------------------------------------------
# VPC Endpoints
# --------------------------------------------------

# Gateway endpoint provides private connectivity to S3
# from resources in the private subnets.
#
# S3 traffic uses the endpoint rather than traversing
# the NAT Gateway, reducing unnecessary NAT data processing charges.
resource "aws_vpc_endpoint" "s3" {
  vpc_id            = aws_vpc.main.id
  service_name      = "com.amazonaws.${var.aws_region}.s3"
  vpc_endpoint_type = "Gateway"

  route_table_ids = [
    aws_route_table.private.id
  ]

  tags = {
    Name = "${local.name_prefix}-s3-endpoint"
  }
}

