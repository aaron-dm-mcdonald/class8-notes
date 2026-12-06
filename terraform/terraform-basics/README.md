# Terraform Introduction

## Table of Contents

- [Table of Contents](#table-of-contents)
- [Goals](#goals)
- [Prereqs](#prereqs)
  - [What the script does](#what-the-script-does)
- [Why is this tool needed?](#why-is-this-tool-needed)
  - [Console (ClickOps)](#console-clickops)
  - [API](#api)
  - [AWS CLI](#aws-cli)
  - [The Terraform Solution](#the-terraform-solution)
- [Understanding Terraform](#understanding-terraform)
  - [What is Terraform?](#what-is-terraform)
  - [Declarative vs Imperative](#declarative-vs-imperative)
  - [Idempotency](#idempotency)
  - [State](#state)
- [File Structure](#file-structure)
- [Terraform Workflow](#terraform-workflow)
- [Key terms](#key-terms)

## Goals

- Verify computer is set up correctly
- Why Terraform is useful over API Calls, AWS Console, AWS CLI, etc.
- High level overview of Terraform and IaC
- Terraform workflow

## Prereqs

Today there are several prereqs for class. There is a script that will automatically check these. If your computer doesn't pass these checks then you can't use Terraform today.

**For Windows users:** You should run Git Bash as an administrator.

Run this command:
```bash
curl https://raw.githubusercontent.com/aaron-dm-mcdonald/class8-notes/refs/heads/main/terraform/terraform-basics/assets/check.sh | bash
```

If you get a revocation error, run this instead:
```bash
curl --ssl-no-revoke https://raw.githubusercontent.com/aaron-dm-mcdonald/class8-notes/refs/heads/main/terraform/terraform-basics/assets/check.sh | bash
```

### What the script does

The script checks the following:
- AWS CLI installed, configured and authenticated
- Terraform binary is installed and up to date
- TheoWAF folder present at `~/Documents/TheoWAF/class8/SEIR_Foundations/AWS/Terraform`
- Creates a .gitignore file

It will create the TheoWAF folder structure if needed and will download a .gitignore file configured for Terraform projects.

## Why is this tool needed?

### Console (ClickOps)
![](./assets/vpc-creation.PNG)

**Cons of ClickOps:**
- Difficult to reproduce across environments (dev, staging, prod)
- Not self-documenting: no record of what you clicked or why
- Impossible to automate or version control

### API
An API (Application Programming Interface) is at the heart of AWS; other cloud platforms; and any other website. It allows programs, services, and computers to communicate with AWS. Every action in the AWS console actually makes API calls behind the scenes.

**API call example:**
```
https://ec2.amazonaws.com/?Action=CreateVpc
&CidrBlock=10.0.0.0/16
&InstanceTenancy=default
&TagSpecification.1.ResourceType=vpc
&TagSpecification.1.Tag.1.Key=Name
&TagSpecification.1.Tag.1.Value=demo-vpc
&AUTHPARAMS
```

**Cons of direct API calls:**
- Extremely verbose and error prone
- Requires manual authentication handling
- Not designed for human interaction
- No state tracking: you have to manually track what you've created
- Hard to make small edits

**Reference:** [AWS EC2 CreateVpc API Documentation](https://docs.aws.amazon.com/AWSEC2/latest/APIReference/API_CreateVpc.html)

### AWS CLI
The AWS CLI wraps the AWS API in a more user-friendly command-line interface.

```bash
aws ec2 create-vpc --cidr-block "10.0.0.0/16" --instance-tenancy "default" --tag-specifications 'ResourceType=vpc,Tags=[{Key=Name,Value=demo-vpc}]'
```

**Cons of AWS CLI:**
- Many flags needed for the many parameters
- Different commands needed for create, update, and delete operations
- Easy to make mistakes
- No state tracking: CLI doesn't remember what resources it created
- No idempotency: running the same command twice creates duplicate resources

### The Terraform Solution

Terraform solves these problems by:
- Using declarative code (describe what you want, not how to create it as in the imperative method)
- Maintaining state (knows what exists and what needs to change)
- Being idempotent (safe to run multiple times)
- Managing dependencies automatically
- Supporting version control
- Enabling code reuse through modules

## Understanding Terraform

### What is Terraform?

Terraform is an infrastructure as code (IaC) tool that lets you define, provision, query and manage cloud resources (and other software/tools/platforms) using a declarative configuration language. Instead of clicking through the AWS console or writing complex API calls, you write code that describes your desired infrastructure, and Terraform handles all the API calls and sequencing needed to make it happen.

**Official documentation:** [Terraform Docs](https://developer.hashicorp.com/terraform/docs)

### Declarative vs Imperative

There are two general approaches to managing infrastructure or using code in general:

**Imperative:** You describe the steps needed to accomplish something. You tell the computer HOW to do something.

For example:
- First create a VPC
- Second create a subnet
- Third create an internet gateway
- Fourth attach an internet gateway to the VPC

**Declarative:** You describe the desired end state. You tell the computer WHAT you want, and it figures out HOW to accomplish it.

For example:
- I want a VPC with a subnet
- I want an internet gateway attached to the VPC

Terraform is declarative. You describe the infrastructure you want, and Terraform determines what actions are necessary to reach that desired state.

### Idempotency

Idempotency means running the same Terraform configuration multiple times produces the same result. If you run `terraform apply` and nothing in your configuration changed, Terraform won't modify anything.

This is different from a shell or python script that creates resources - running the script twice would try to create everything twice and fail. Terraform is declarative: you describe the desired end state, and Terraform figures out how to get there.

### State

Terraform state is how Terraform keeps track of the infrastructure it manages. It maintains a mapping between the resources defined in your configuration and the actual resources that exist in your cloud environment.

State allows Terraform to:
- Know which resources it manages
- Track resource attributes and metadata
- Determine what needs to be created, modified, or destroyed
- Identify relationships and dependencies between resources
- Detect changes between the recorded state and actual infrastructure

By default, Terraform stores state locally by default in a file called `terraform.tfstate`. For team environments, state is typically stored remotely using a backend (such as an S3 bucket).

**Important:** State files can contain sensitive information, including passwords and other secrets. Never manually edit state files or commit them to version control. Use remote state and appropriate access controls for shared environments.

## File Structure

- Terraform loads every `*.tf` file in a directory and merges them into one configuration.
- File names and the order of the code does not matter (although most times there is a logical way to organize it)
- Common convention: `main.tf`, `providers.tf`,`outputs.tf`,`variables.tf`, etc.
- `terraform fmt` normalizes indentation and alignment.

Terraform calls folders/directories "Modules" however for now we will only use one directory. Terraform calls this directory the *root module*. In errors or other messages you may see that term. Terraform will consider the directory that is your working directory to be your desired root module unless you specify otherwise. 

You could have all the code in one files or twenty files and the code will execute the same if its all in one directory. 

## Terraform Workflow

```bash

# Initialize working directory: downloads provider plugins, generates lock file, etc
terraform init

# Validate HCL syntax and configuration (check your "grammar", not if it "makes sense" otherwise known as semantically correct)
terraform validate

# Show execution plan: preview what will change, also known as a dry-run. When using terraform noninteractively this is used to generate the excution plan to be used later.
terraform plan

# Apply changes: actually create/modify/destroy infrastructure
terraform apply

# Destroy all resources managed by this configuration
terraform destroy
```

**Typical workflow:**
1. Write or modify `.tf` files
2. Run `terraform validate` to check syntax
3. Run `terraform plan` to see what will change
4. Review the plan carefully
5. Run `terraform apply` to make the changes
6. Terraform updates the state file automatically

**CLI documentation:** [Terraform CLI Commands](https://developer.hashicorp.com/terraform/cli/commands)

## Key terms

- **IaC (Infrastructure as Code):** The practice of managing infrastructure through code rather than manual configuration. Terraform is an IaC tool that allows us to write code that interacts with cloud provider APIs.

- **Terraform:** An open-source IaC tool created by HashiCorp for cloud automation. Cloud agnostic (works on AWS, Azure, GCP, etc.), widely used, simple declarative language, and extensive community support.

- **State:** A JSON file (`terraform.tfstate`) that keeps track of what infrastructure Terraform is managing, the current attributes of each resource, and metadata. This is how Terraform knows what already exists vs. what needs to be created or changed. **Never manually edit this file.**

- **Idempotency:** A critical property of Terraform; running `terraform apply` multiple times with the same configuration produces the same result. Terraform won't recreate or modify resources unless your code changes or state drift is detected.

- **Execution Plan:** Generated by `terraform plan`, this shows exactly what Terraform will do before it does it; what resources will be created, modified, or destroyed, and in what order. This is Terraform's "dry run" feature.

- **State Drift:** When the actual infrastructure  differs from what's recorded in the Terraform state file. This can happen if someone manually changes resources in the console. Terraform can detect and correct drift using `terraform plan` and `terraform apply` or using more complex approches like importing resources created manually.

