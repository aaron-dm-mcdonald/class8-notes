# Reference to Public VPC

Scope: provisioning an AWS VPC with three public subnets across three availability zones, an Internet Gateway, and a route table that provides internet routing.

## Table of Contents

- [What This Provisions](#what-this-provisions)
- [AWS Provider](#aws-provider)
  - [Terraform and Provider Requirements](#terraform-and-provider-requirements)
  - [Provider Configuration](#provider-configuration)
  - [Default Tags](#default-tags)
- [Virtual Private Cloud](#virtual-private-cloud)
  - [CIDR Block](#cidr-block)
  - [DNS Support and Hostnames](#dns-support-and-hostnames)
- [VPC Subnets](#vpc-subnets)
  - [Subnet Configuration](#subnet-configuration)
  - [Availability Zones](#availability-zones)
  - [CIDR Blocks](#cidr-blocks)
- [Internet Gateway](#internet-gateway)
- [Route Table and Associations](#route-table-and-associations)
  - [Default Route](#default-route)
  - [Subnet Associations](#subnet-associations)
  - [How Internet Routing Works](#how-internet-routing-works)
- [File Organization](#file-organization)
- [Learning Resources](#learning-resources)

---

## What This Provisions

This project creates a basic AWS VPC with three public subnets distributed across three availability zones.

- 1 VPC (`10.10.0.0/16`)
- 3 Public Subnets (one per availability zone)
- 1 Internet Gateway
- 1 Public Route Table
- 3 Route Table Associations (one for each subnet)
- Default route (`0.0.0.0/0`) directing internet-bound traffic to the Internet Gateway

**Note:** This configuration provisions networking infrastructure only. It does not create EC2 instances, security groups, or assign public IP addresses to instances.

## AWS Provider

The AWS provider is a plugin that allows Terraform to interact with AWS APIs and manage AWS infrastructure.

### Terraform and Provider Requirements

The `terraform` block defines requirements for Terraform itself and the providers needed by the configuration.

```hcl
terraform {
  required_version = ">= 1.3"

  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = "~> 6.0"
    }
  }
}
```

**Terraform Version**

```hcl
required_version = ">= 1.3"
```

- Specifies the minimum Terraform binary version required to run this configuration.
- Terraform 1.3 or higher is required.
- This does not install or upgrade Terraform.

**Required Providers**

```hcl
required_providers {
  aws = {
    source  = "hashicorp/aws"
    version = "~> 6.0"
  }
}
```

| Argument | Description |
|---|---|
| `source` | Identifies where Terraform downloads the provider. |
| `version` | Specifies the acceptable provider version constraint. |

The `~> 6.0` version constraint allows AWS provider versions in the 6.x series but excludes version 7.0 and higher.

[Terraform AWS Provider Documentation](https://registry.terraform.io/providers/hashicorp/aws/latest/docs)

[Terraform Requirements Documentation](https://developer.hashicorp.com/terraform/language/terraform)

### Provider Configuration

The `provider` block configures how Terraform communicates with AWS.

```hcl
provider "aws" {
  region = "us-east-1"

  default_tags {
    tags = {
      ManagedBy = "Terraform"
    }
  }
}
```

**Region**

```hcl
region = "us-east-1"
```

- Specifies the AWS region where resources will be provisioned.
- Resources using this provider configuration will default to `us-east-1`.
- Individual resources do not need to specify a region unless overriding the provider configuration.

**Authentication**

Terraform uses the AWS provider's standard credential chain to authenticate with AWS.

Common authentication methods include:

1. AWS CLI profiles.
2. Environment variables.
3. IAM roles (recommended for AWS-hosted workloads and CI/CD).

Credentials should not be hardcoded into Terraform configuration files.

[AWS Provider Authentication and Configuration Documentation](https://registry.terraform.io/providers/hashicorp/aws/latest/docs#authentication-and-configuration)

### Default Tags

The `default_tags` block automatically applies tags to supported AWS resources managed by this provider.

```hcl
default_tags {
  tags = {
    ManagedBy = "Terraform"
  }
}
```

This configuration applies the following tag to resources:

| Key | Value |
|---|---|
| `ManagedBy` | `Terraform` |

Resources can also define their own tags. For example:

```hcl
tags = {
  Name = "Terraform-VPC"
}
```

The resource-specific tags are combined with the provider's default tags.

Benefits of default tags:

- Reduces repetitive configuration.
- Provides consistent resource tagging.
- Makes resource ownership and management easier.
- Helps with cost allocation and resource identification.

[AWS Provider Default Tags Documentation](https://registry.terraform.io/providers/hashicorp/aws/latest/docs#default_tags)

---

## Virtual Private Cloud

An AWS VPC (Virtual Private Cloud) is a logically isolated network within AWS where you can provision resources such as EC2 instances, subnets, and gateways.

In Terraform, the `aws_vpc` resource provisions a new VPC.

```hcl
resource "aws_vpc" "main" {
  cidr_block           = "10.10.0.0/16"

  enable_dns_hostnames = true
  enable_dns_support   = true

  tags = {
    Name = "Terraform-VPC"
  }
}
```

### CIDR Block

```hcl
cidr_block = "10.10.0.0/16"
```

The CIDR block defines the IPv4 address range available within the VPC.

- `10.10.0.0` is the network address.
- `/16` represents the network prefix length.
- This provides 65,536 total IPv4 addresses within the VPC address range.

The VPC CIDR block must be large enough to accommodate the subnets you intend to create.

**Note:** Subnet CIDR blocks must fall within the VPC's CIDR range and cannot overlap with one another.

### DNS Support and Hostnames

```hcl
enable_dns_hostnames = true
enable_dns_support   = true
```

These Boolean arguments control DNS functionality within the VPC.

| Argument | Description |
|---|---|
| `enable_dns_support` | Enables DNS resolution through the Amazon-provided DNS server. |
| `enable_dns_hostnames` | Enables DNS hostnames for instances with public IP addresses. |

Both settings are enabled in this configuration.

[AWS VPC Resource Documentation](https://registry.terraform.io/providers/hashicorp/aws/latest/docs/resources/vpc)

---

## VPC Subnets

A subnet is a subdivision of a VPC's IP address range. Subnets allow you to organize resources into separate network segments.

This configuration provisions three subnets within the VPC, each in a different availability zone.

```hcl
resource "aws_subnet" "main_a" {
  availability_zone = "us-east-1a"
  cidr_block        = "10.10.1.0/24"
  vpc_id            = aws_vpc.main.id

  tags = {
    Name = "Terraform-subnet-a"
  }
}

resource "aws_subnet" "main_b" {
  availability_zone = "us-east-1b"
  cidr_block        = "10.10.2.0/24"
  vpc_id            = aws_vpc.main.id

  tags = {
    Name = "Terraform-subnet-b"
  }
}

resource "aws_subnet" "main_c" {
  availability_zone = "us-east-1c"
  cidr_block        = "10.10.3.0/24"
  vpc_id            = aws_vpc.main.id

  tags = {
    Name = "Terraform-subnet-c"
  }
}
```

### Subnet Configuration

Each `aws_subnet` resource requires a VPC ID and CIDR block. This configuration also specifies an availability zone.

| Argument | Description |
|---|---|
| `vpc_id` | Identifies which VPC the subnet belongs to. |
| `cidr_block` | Defines the subnet's IPv4 address range. |
| `availability_zone` | Specifies the availability zone where AWS creates the subnet. |
| `tags` | Assigns identifying tags to the subnet. |

### Availability Zones

```hcl
availability_zone = "us-east-1a"
```

An availability zone (AZ) is an isolated location within an AWS region.

This configuration distributes the three subnets across:

- `us-east-1a`
- `us-east-1b`
- `us-east-1c`

Distributing subnets across availability zones provides a foundation for building highly available infrastructure.

**Note:** Availability zone names are mapped to underlying zones on a per-account basis. The names are not guaranteed to represent the same physical zone across different AWS accounts.

[AWS Availability Zone IDs Documentation](https://docs.aws.amazon.com/ram/latest/userguide/working-with-az-ids.html)

### CIDR Blocks

Each subnet uses a `/24` CIDR block.

| Subnet | Availability Zone | CIDR Block | Total IPv4 Addresses |
|---|---|---|---|
| `main_a` | `us-east-1a` | `10.10.1.0/24` | 256 |
| `main_b` | `us-east-1b` | `10.10.2.0/24` | 256 |
| `main_c` | `us-east-1c` | `10.10.3.0/24` | 256 |

AWS reserves five IPv4 addresses in each subnet, leaving 251 available for use.

**Important:** Creating a subnet does not automatically make it public or private. Its routing configuration determines whether it is public or private.

[AWS Subnet Resource Documentation](https://registry.terraform.io/providers/hashicorp/aws/latest/docs/resources/subnet)

---

## Internet Gateway

An Internet Gateway (IGW) is a horizontally scaled, redundant, and highly available AWS-managed component that allows communication between resources in a VPC and the internet.

In this configuration, the Internet Gateway is attached to the VPC.

```hcl
resource "aws_internet_gateway" "main" {
  vpc_id = aws_vpc.main.id

  tags = {
    Name = "Terraform-IGW"
  }
}
```

**Arguments**

| Argument | Description |
|---|---|
| `vpc_id` | Identifies the VPC to which the Internet Gateway will be attached. |
| `tags` | Assigns identifying tags to the Internet Gateway. |

The following reference connects the Internet Gateway to the VPC:

```hcl
vpc_id = aws_vpc.main.id
```

Terraform automatically recognizes this reference as a dependency and creates the VPC before the Internet Gateway.

**Important:** An Internet Gateway alone does not provide internet connectivity to a subnet. A route table must also contain a route directing internet-bound traffic to the gateway.

[AWS Internet Gateway Resource Documentation](https://registry.terraform.io/providers/hashicorp/aws/latest/docs/resources/internet_gateway)

[AWS Internet Gateway Documentation](https://docs.aws.amazon.com/vpc/latest/userguide/VPC_Internet_Gateway.html)

---

## Route Table and Associations

A route table contains rules (routes) that determine where network traffic is directed.

This configuration creates one public route table and associates all three subnets with it.

```hcl
resource "aws_route_table" "public" {
  vpc_id = aws_vpc.main.id

  route {
    cidr_block = "0.0.0.0/0"
    gateway_id = aws_internet_gateway.main.id
  }

  tags = {
    Name = "public"
  }
}
```

### Default Route

```hcl
route {
  cidr_block = "0.0.0.0/0"
  gateway_id = aws_internet_gateway.main.id
}
```

The `route` block defines a routing rule within the route table.

| Argument | Description |
|---|---|
| `cidr_block` | Specifies the destination IP address range for the route. |
| `gateway_id` | Specifies the Internet Gateway that receives matching traffic. |

**Understanding `0.0.0.0/0`**

`0.0.0.0/0` represents all IPv4 addresses.

This makes the route a default route: traffic that does not match a more specific route is directed to the Internet Gateway.

```text
Destination: 0.0.0.0/0
Target:      Internet Gateway
```

This is what allows the associated subnets to function as public subnets.

[AWS Route Table Resource Documentation](https://registry.terraform.io/providers/hashicorp/aws/latest/docs/resources/route_table)

### Subnet Associations

A route table association connects a subnet to a route table.

In this configuration, all three subnets are associated with the same public route table.

```hcl
resource "aws_route_table_association" "public_a" {
  subnet_id      = aws_subnet.main_a.id
  route_table_id = aws_route_table.public.id
}

resource "aws_route_table_association" "public_b" {
  subnet_id      = aws_subnet.main_b.id
  route_table_id = aws_route_table.public.id
}

resource "aws_route_table_association" "public_c" {
  subnet_id      = aws_subnet.main_c.id
  route_table_id = aws_route_table.public.id
}
```

| Argument | Description |
|---|---|
| `subnet_id` | Identifies the subnet being associated. |
| `route_table_id` | Identifies the route table to associate with the subnet. |

Each association references the IDs of previously defined resources.

For example:

```hcl
subnet_id      = aws_subnet.main_a.id
route_table_id = aws_route_table.public.id
```

This associates `main_a` with the `public` route table.

Because all three subnets use the same route table, they inherit the same routing rules.

[AWS Route Table Association Resource Documentation](https://registry.terraform.io/providers/hashicorp/aws/latest/docs/resources/route_table_association)

### How Internet Routing Works

The following illustrates how the resources work together:

```text
                    Internet
                       |
                       |
              Internet Gateway
                       |
                       |
                Public Route Table
                  0.0.0.0/0
                       |
             ---------------------
             |         |         |
           Subnet A  Subnet B  Subnet C
           10.10.1.0 10.10.2.0 10.10.3.0
             /24       /24       /24
             |         |         |
           us-east-1a us-east-1b us-east-1c
```

**What makes these subnets public?**

A subnet is considered public when its associated route table contains a route to an Internet Gateway.

However, internet connectivity also requires:

- A public IPv4 address or Elastic IP on the resource.
- Security group rules permitting the required traffic.
- Network ACL rules permitting the required traffic.
- Appropriate operating system and application configuration.

**Note:** This project does not set `map_public_ip_on_launch = true` on the subnet resources. Therefore, instances launched into these subnets will not automatically receive public IPv4 addresses through the subnet configuration.

[AWS Public Subnets Documentation](https://docs.aws.amazon.com/vpc/latest/userguide/configure-subnets.html)

---

## File Organization

This project separates Terraform configuration into individual files based on the infrastructure components they manage.

| File | Description |
|---|---|
| `00-auth.tf` | Terraform version requirements, AWS provider requirements, provider configuration, and default tags. |
| `01-vpc.tf` | VPC resource definition. |
| `02-subnet.tf` | Three subnet resource definitions. |
| `03-igw.tf` | Internet Gateway resource definition. |
| `05-rtb.tf` | Public route table and subnet associations. |

**Note:** Terraform automatically loads all `.tf` files in the working directory. The numeric prefixes are organizational and do not determine the order in which Terraform executes the files.

---

## Learning Resources

**Official Terraform Documentation**

- [Terraform AWS Getting Started Tutorial](https://developer.hashicorp.com/terraform/tutorials/aws-get-started)
- [Terraform Language Reference](https://developer.hashicorp.com/terraform/language)
- [Terraform CLI Documentation](https://developer.hashicorp.com/terraform/cli)
- [Terraform AWS Provider Documentation](https://registry.terraform.io/providers/hashicorp/aws/latest/docs)

**Terraform AWS Resource Documentation**

- [AWS VPC Resource](https://registry.terraform.io/providers/hashicorp/aws/latest/docs/resources/vpc)
- [AWS Subnet Resource](https://registry.terraform.io/providers/hashicorp/aws/latest/docs/resources/subnet)
- [AWS Internet Gateway Resource](https://registry.terraform.io/providers/hashicorp/aws/latest/docs/resources/internet_gateway)
- [AWS Route Table Resource](https://registry.terraform.io/providers/hashicorp/aws/latest/docs/resources/route_table)
- [AWS Route Table Association Resource](https://registry.terraform.io/providers/hashicorp/aws/latest/docs/resources/route_table_association)

**AWS Networking Documentation**

- [Amazon VPC Overview](https://docs.aws.amazon.com/vpc/latest/userguide/what-is-amazon-vpc.html)
- [AWS VPC Subnets](https://docs.aws.amazon.com/vpc/latest/userguide/configure-subnets.html)
- [AWS Internet Gateways](https://docs.aws.amazon.com/vpc/latest/userguide/VPC_Internet_Gateway.html)
- [AWS Route Tables](https://docs.aws.amazon.com/vpc/latest/userguide/VPC_Route_Tables.html)
- [AWS Regions and Availability Zones](https://docs.aws.amazon.com/ram/latest/userguide/working-with-az-ids.html)