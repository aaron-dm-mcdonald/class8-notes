# settings related to terraform itself 
terraform {

  # Requires that "terraform version" return something equal to or higher than 1.3 (terraform binary version)
  required_version = ">= 1.3"

  # This names a required provider (as "aws") to download and install as well as where to get it and that the version must start with 6.x.x
  # Note: Be careful of the two sets of braces
  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = "~> 6.0"
    }
  }

}

# Plugin so Terraform can use AWS APIs 
provider "aws" {
  # Configuration options
  region = "us-east-1"

  # This injects tags on every resource that uses this provider
  default_tags {
    tags = {
      ManagedBy = "Terraform"
    }
  }
}