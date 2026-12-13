# Provisions an AWS VPC
resource "aws_vpc" "main" {
  # region = "" (unneeded as provider sets this)

  cidr_block           = "10.10.0.0/16"

  # examples of Boolean data type
  enable_dns_hostnames = true
  enable_dns_support   = true

  tags = {
    Name = "Terraform-VPC"
  }
}



