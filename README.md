# AWS Proof of Concept Infrastructure

## Overview

This project provides a proof-of-concept AWS infrastructure environment managed using Terraform.

The solution demonstrates a reusable Terraform module that provisions a VPC, public and private subnets, EC2 instances, an Application Load Balancer, IAM roles, an S3 bucket and supporting networking components.

The infrastructure is designed to provide a basic application environment with separation between public-facing and private resources.

## Architecture

The infrastructure is deployed across two Availability Zones within the selected AWS region.

The main components include:

- **VPC:** A dedicated VPC using the `10.0.0.0/16` CIDR range.
- **Public subnets:** Two public subnets hosting internet-facing resources.
- **Private subnets:** Two private subnets hosting resources without direct public IP addresses.
- **Internet Gateway:** Provides internet connectivity for public subnet resources.
- **NAT Gateway:** Provides outbound internet connectivity for private subnet resources.
- **EC2 instances:** One public and one private instance.
- **Application Load Balancer:** Distributes incoming HTTP traffic to the public EC2 instance.
- **Security Groups:** Restrict inbound application traffic between infrastructure components.
- **IAM roles:** Provide EC2 instances with permissions to access AWS services.
- **S3 bucket:** Provides object storage with encryption, versioning and public access restrictions.
- **S3 Gateway VPC endpoint:** Allows private subnet resources to access S3 without traversing the NAT Gateway.

## Repository Structure

```text
.
├── environments/
│   └── dev/
│       ├── main.tf
│       ├── variables.tf
│       ├── outputs.tf
│       ├── versions.tf
│       ├── terraform.tfvars
│       └── tfplan.txt
│
├── modules/
│   └── poc-infrastructure/
│       ├── main.tf
│       ├── variables.tf
│       ├── outputs.tf
│       └── versions.tf
│
└── README.md
```

### Modules

The `modules/poc-infrastructure` directory contains the reusable infrastructure module.

It defines the AWS resources, input variables, validation rules and outputs.

### Environments

The `environments/dev` directory contains the development environment configuration.

It consumes the reusable module and supplies environment-specific configuration through `terraform.tfvars`.

## Design Decisions

### Reusable Terraform Module

Infrastructure resources are grouped into a reusable module to separate infrastructure implementation from environment-specific configuration.

This allows the same module to be consumed by additional environments in the future.

### Network Segmentation

Public and private subnets are used to separate internet-facing resources from internal resources.

Public resources communicate through the Internet Gateway, while private resources use the NAT Gateway for outbound internet connectivity.

### Availability Zones

Two Availability Zones are used to provide basic infrastructure distribution and support the Application Load Balancer requirement for multiple Availability Zones.

### Security Groups

Security groups restrict inbound traffic between infrastructure components.

The Application Load Balancer accepts HTTP traffic on port 80.

The public EC2 instance accepts HTTP traffic only from the ALB security group.

The private EC2 instance accepts application traffic only from the public EC2 security group.

### IAM

Dedicated IAM roles and instance profiles are assigned to the EC2 instances.

AWS Systems Manager permissions are provided through the AWS-managed `AmazonSSMManagedInstanceCore` policy.

The private EC2 instance receives a dedicated policy allowing access to the project S3 bucket.

### S3 Storage

The S3 bucket uses a randomly generated suffix to reduce the likelihood of global naming conflicts.

Bucket versioning, AES-256 server-side encryption and public access restrictions are enabled.

### Cost Considerations

A single NAT Gateway is used to reduce development environment costs.

An S3 Gateway VPC endpoint is also configured to avoid routing S3 traffic through the NAT Gateway.

For production environments, additional NAT Gateways may be appropriate to improve availability and reduce cross-Availability Zone traffic.

## Prerequisites

- Terraform >= 1.5.0
- AWS provider ~> 6.0
- Random provider ~> 3.0
- AWS account and appropriate permissions for actual deployment

## Deployment

Navigate to the development environment:

```bash
cd environments/dev
```

Initialize Terraform:

```bash
terraform init
```

Validate the configuration:

```bash
terraform validate
```

Review the proposed infrastructure changes:

```bash
terraform plan
```

Deploy the infrastructure:

```bash
terraform apply
```

To remove the infrastructure:

```bash
terraform destroy
```

**Note:** Actual deployment requires valid AWS credentials, a verified AMI ID and appropriate AWS permissions.

## Offline Planning

Due to the absence of AWS account access during development, mock provider credentials and provider validation skip settings were used to support offline configuration testing.

The configured AMI ID and Availability Zones are illustrative values and have not been verified against an AWS account.

These settings are intended for demonstration purposes only and must be replaced with valid AWS configuration before deployment.

The `environments/dev/tfplan.txt` file contains the Terraform plan output supplied as part of the project deliverables.

Offline validation and planning do not confirm that the infrastructure can be successfully deployed to AWS.

## Additional Design Decisions and Assumptions

The supplied architecture diagram does not specify the applications or services running on the EC2 instances.

The following implementation decisions were made:

- Nginx is installed on the public EC2 instance to provide a basic HTTP endpoint for demonstrating connectivity through the Application Load Balancer.
- The private EC2 instance is deployed without a public IP address.
- Communication from the public EC2 instance to the private EC2 instance is permitted through security group rules using private VPC networking.
- A NAT Gateway provides outbound internet connectivity for resources in the private subnets.
- An S3 Gateway VPC Endpoint provides private connectivity to the S3 bucket without requiring traffic to traverse the NAT Gateway.
- A single NAT Gateway is used to reduce costs in the development environment. This is not intended to provide production-grade high availability.
- AWS Systems Manager is used as the preferred management mechanism rather than exposing SSH access.
- Separate IAM roles are assigned to the public and private EC2 instances to follow the principle of least privilege.
- The Application Load Balancer is deployed across two Availability Zones to satisfy AWS subnet requirements and provide a foundation for future high availability.
- Availability Zones and an AMI ID are supplied through Terraform input variables rather than discovered dynamically. This supports offline Terraform planning and configuration validation without requiring an active AWS account or AWS API access. In a production environment, the aws_availability_zones and aws_ssm_parameter data sources would be used to dynamically discover the Availability Zones and latest Amazon Linux AMI available for the AWS account in the selected region, improving portability and reducing the risk of referencing unavailable Availability Zones or AMIs.
- The public and private subnet CIDR lists are required to contain matching numbers of subnets, with at least two of each.

These decisions provide a functional proof-of-concept while keeping the infrastructure aligned with the supplied architecture.

## Future Improvements

Potential improvements for a production implementation include:

- Retrieve AMI IDs dynamically using AWS Systems Manager Parameter Store.
- Discover Availability Zones dynamically through AWS data sources.
- Introduce HTTPS using AWS Certificate Manager.
- Deploy one NAT Gateway per Availability Zone.
- Introduce remote Terraform state storage and state locking.
- Add automated Terraform validation and security scanning through CI/CD.
- Introduce monitoring and logging through Amazon CloudWatch.
- Consider restricting outbound security group rules.
- Introduce a dedicated application deployment process.
