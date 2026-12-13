# Provision subnets for our VPC
resource "aws_subnet" "main_a" {
  availability_zone       = "us-east-1a"   # Subnets need an AZ
  cidr_block              = "10.10.1.0/24" # Note the /24 mask
  vpc_id                  = aws_vpc.main.id
  map_public_ip_on_launch = true

  tags = {
    "Name" = "Terraform-subnet-a"
  }
}

resource "aws_subnet" "main_b" {
  availability_zone       = "us-east-1b"
  cidr_block              = "10.10.2.0/24"
  vpc_id                  = aws_vpc.main.id
  map_public_ip_on_launch = true

  tags = {
    "Name" = "Terraform-subnet-b"
  }
}

resource "aws_subnet" "main_c" {
  availability_zone       = "us-east-1c"
  cidr_block              = "10.10.3.0/24"
  vpc_id                  = aws_vpc.main.id
  map_public_ip_on_launch = true

  tags = {
    "Name" = "Terraform-subnet-c"
  }
}

