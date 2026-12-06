# Terraform Basic Syntax

Scope: the `terraform`, `provider`, and `resource` blocks, and the syntax needed to read and write them.

## Table of Contents

- [Comments](#comments)
- [HCL Core Syntax](#hcl-core-syntax)
  - [Block Syntax](#block-syntax)
  - [Arguments](#arguments)
  - [Nested Blocks](#nested-blocks)
  - [Example](#example)
  - [Identifiers](#identifiers)
- [The `terraform` Block](#the-terraform-block)
  - [Contents](#contents)
  - [`required_providers` Entries](#required_providers-entries)
  - [Version Constraints](#version-constraints)
- [The `provider` Block](#the-provider-block)
  - [Example](#example-1)
- [The `resource` Block](#the-resource-block)
  - [Syntax](#syntax)
  - [Example](#example-2)
  - [Anatomy](#anatomy)
  - [Local Name Rules](#local-name-rules)
- [Arguments vs. Attributes](#arguments-vs-attributes)
  - [Argument Kinds](#argument-kinds)
- [Dot Notation](#dot-notation)
  - [Referencing Resources](#referencing-resources)
- [Primitive Data Types](#primitive-data-types)
  - [String](#string)
  - [Number](#number)
  - [Boolean](#boolean)
  - [Automatic Type Conversion](#automatic-type-conversion)
- [Key Terms](#key-terms)

---

## Comments

Comments are text that are ignored by Terraform. Use comments to explain decisions in code that are not obvious. Remember that Terraform is very self-documenting so comments
are used sparingly. For your own projects you can use them to explain parts of the code you had issues with, arguments that are not common, or link helpful documentation. 

```hcl

# single-line comment (preferred)
// also single-line

/*
  multi-line
*/
```

---

## HCL Core Syntax

Terraform is written in **HCL** (HashiCorp Configuration Language). HCL has two core constructs: **blocks** and **arguments**. The `terraform`, `provider`, and `resource` blocks are all built from them.  

### Block Syntax

Everything in HCL is contained in blocks wrapped with braces. There will never be code outside of blocks, except other blocks. 

```hcl
<BLOCK_TYPE> "Label1" "Label2" {
  # Your code here    
}
```

New lines and spacing do not affect how Terraform runs. You can add extra lines or spaces to keep the code readable. 

Keep in mind that blocks can have the same block type repeated multiple times. Block **labels** depend on the block type. Some have no labels, some have one label
and some have two. 

| Part | Description |
|---|---|
| **Block type** | Keyword that starts the block. It decides what the block means and how many labels it takes. |
| **Labels** | Zero or more quoted strings after the type. The count is fixed by the block type. |
| **Body** | Everything between `{` and `}`: arguments and/or nested blocks. |

### Arguments

An argument assigns a value to a name inside a block body. An argument consists of an identifier (argument name) and an expression (value) with an `=` between them.

```hcl
<IDENTIFIER> = <EXPRESSION>
```

```hcl
instance_type = "t3.micro"
region        = "us-east-1"
tags          = { Name = "web" }
subnet_id     = aws_subnet.public.id
```

- The value can be a literal (discussed later, think of it as a constant), a reference to another object, or any other expression (that we won't cover today).
- An argument name can appear at most once per block (unlike blocks).
- No commas between arguments; one per line.
- Align the `=` signs in a group. `terraform fmt` does this automatically.

### Nested Blocks

It is common to use **Nested Blocks**. This is simply a block inside another block's body. It has a type (and sometimes labels) but **no `=`**. 

```hcl
<BLOCK_TYPE> {   

  <NESTED_BLOCK_TYPE_1> {            
    # your code here
  }

  <NESTED_BLOCK_TYPE_2> {            
    # your code here
  }
}
```

### Example

```hcl
resource "aws_instance" "web" {
  ami = "ami-0abcdef1234567890"  # argument

  root_block_device {            # nested block: no "="
    volume_size = 20
  }

  tags = {                       # argument: has "=", value is a map
    Name = "web"
  }
}
```

The `=` is the quickest way to tell them apart:

| Syntax | Construct |
|---|---|
| `name = value` | Argument |
| `name { ... }` | Nested block |

A nested block type may repeat (e.g. several `ingress` blocks in a security group) if the schema allows it, while arguments will not ever be repeated.

### Identifiers

- Letters, digits, underscores, and hyphens (style guide as recommended against caps and hyphens)
- Must not start with a digit
- Case-sensitive
- Convention: `snake_case`
- You should avoid repeating labels (discussed later)

## The `terraform` Block

Configures Terraform itself: required CLI version, required providers, and where state is stored. Only constant values are allowed here. No references to other objects.

```hcl
terraform {
  required_version = ">= 1.5.0"

  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = "~> 5.0"
    }
  }

  backend "s3" {
    bucket = "my-tf-state"
    key    = "prod/terraform.tfstate"
    region = "us-east-1"
  }
}
```

### Contents

| Item | Purpose |
|---|---|
| `required_version` | Constraint on the Terraform CLI version. Terraform errors if the running version doesn't match. |
| `required_providers` | Nested block mapping each provider's local name to its `source` and `version`. |
| `backend "<type>"` | Nested block (1 label) setting where state is stored (`local`, `s3`, `gcs`, `azurerm`, ...). One per configuration. |

### `required_providers` entries

```hcl
<LOCAL_NAME> = {
  source  = "<HOSTNAME>/<NAMESPACE>/<TYPE>"   # hostname defaults to registry.terraform.io
  version = "<CONSTRAINT>"
}
```

- `source = "hashicorp/aws"` means namespace `hashicorp`, type `aws`.
- The **local name** (`aws`) is what the `provider` block label and resource type prefixes refer to.

### Version Constraints

[Version Contraints](https://developer.hashicorp.com/terraform/language/expressions/version-constraints)

---

## The `provider` Block

Configures a provider plugin, the component that talks to an API (AWS, GCP, Kubernetes, ...). The single label is the provider's **local name** from `required_providers`.

```hcl
provider "<NAME>" {
  <ARGUMENT> = <EXPRESSION>
}
```

- Available arguments are defined by the provider (check its docs). For AWS: `region`, `profile`, `assume_role`, etc.
- Unlike the `terraform` block, provider arguments can use expressions and references.
- Avoid hardcoding credentials. Prefer environment variables, shared config files, or IAM roles.
- [AWS Provider documentation](https://registry.terraform.io/providers/hashicorp/aws/latest/docs)

### Example

```hcl
provider "aws" {
  region  = "us-east-1"
  profile = "default"
}
```

---

## The `resource` Block

Declares a piece of infrastructure for Terraform to create and manage. The prefix of the resource type (before the first `_`) is matched to a provider name: `aws_s3_bucket` uses `aws`. 

The local name is the name that **Terraform** uses to refer to the resource. The cloud never sees the local name. 

### Syntax

```hcl
resource "<PROVIDER_NAME>_<RESOURCE_TYPE>" "<LOCAL_NAME>" {
  <ARGUMENT> = <VALUE>

  <NESTED_BLOCK_TYPE> {
    <ARGUMENT> = <VALUE>
  }
}
```

### Example

```hcl
resource "aws_instance" "web" {
  ami           = "ami-0abcdef1234567890"
  instance_type = "t3.micro"
  subnet_id     = aws_subnet.public.id

  root_block_device {
    volume_size = 20
    volume_type = "gp3"
  }

  tags = {
    Name = "web-server"
  }
}
```

### Anatomy

| Part | Example | Notes |
|---|---|---|
| Keyword | `resource` | Block type |
| Resource type | `"aws_instance"` | Defined by the provider. Prefix (`aws`) selects the provider. |
| Local name | `"web"` | Your name for it, unique within that resource type in the module. Not the real-world name. |
| Body | `{ ... }` | Arguments and nested blocks |

The pair `aws_instance.web` is the resource's **address**. It is how you reference it elsewhere and how it appears in plans and state.

### Local Name Rules

- Same identifier rules as above
- Convention: `snake_case`, descriptive, don't repeat the resource type (`aws_instance.web`, not `aws_instance.instance_web`)

---

## Arguments vs. Attributes

| | Arguments | Attributes |
|---|---|---|
| Direction | **Input**: values you write | **Output**: values you read |
| Where | Inside the block body | Referenced from elsewhere |
| Set by | You | You (echoed back) **and** the provider after creation |
| Example | `instance_type = "t3.micro"` | `aws_instance.web.public_ip` |

Every argument can also be read as an attribute, but not every attribute is an argument. Many attributes are **computed**: they exist only after the resource is created.

```hcl
resource "aws_instance" "web" {
  ami           = "ami-0abcdef1234567890"   # argument
  instance_type = "t3.micro"                # argument
}

# aws_instance.web.instance_type  -> argument

# aws_instance.web.id             -> computed, assigned by AWS

# aws_instance.web.arn            -> computed

# aws_instance.web.public_ip      -> computed
```

### Argument Kinds 

- **Required**: must be set, or `terraform validate` fails
- **Optional**: may be omitted
- **Optional + Computed**: omit it and the provider picks a value; set it and yours is used, think of these as default values 
- **Computed only** (listed under "Attribute Reference"): can't be set, only read

The "Argument Reference" and "Attribute Reference" sections of each resource's registry page map onto this split.

---

## Dot Notation

Dot notation is how you reference other blocks of code or values. Specifically, we will look at referencing to resources. 

```
<RESOURCE_TYPE>.<LOCAL_NAME>.<ATTRIBUTE>
```

`resource` is **not** part of the reference: write `aws_instance.web.id`, not `resource.aws_instance.web.id`.

### Referencing Resources

```hcl
resource "aws_vpc" "main" {
  cidr_block = "10.0.0.0/16"
}

resource "aws_subnet" "public" {
  vpc_id     = aws_vpc.main.id          # <TYPE>.<NAME>.<ATTR>
  cidr_block = "10.0.1.0/24"
}
```

Referencing another resource's attribute creates an **implicit dependency**: Terraform creates `aws_vpc.main` before `aws_subnet.public`.

---

## Primitive Data Types

Argument values are built from three primitive types: `string`, `number`, `bool`. (Collections like lists and maps are built from these.)

### string

Text in double quotes.

```hcl
bucket = "my-app-logs"
region = "us-east-1"
```

Single quotes are **not** string delimiters in HCL.

### number

Integers and floats share one type. No quotes.

```hcl
whole       = 3
decimal    = 0.75
negative    = -5
sci         = 1.5e3      # 1500
```

### Boolean

`true` or `false`, lowercase. No quotes.

```hcl
monitoring = true
ebs_optimized = false
```

### Automatic Type Conversion

Terraform converts between primitives when unambiguous:

| From | To | Result |
|---|---|---|
| `"5"` (string) | number | `5` |
| `5` (number) | string | `"5"` |
| `"true"` (string) | bool | `true` |
| `true` (bool) | string | `"true"` |
| `"yes"` (string) | bool | **error** |
| `1` (number) | bool | **error** |

## Key Terms

- **HCL (HashiCorp Configuration Language):** Terraform's declarative configuration language. More human-readable than JSON and YAML. While primarily declarative (you describe what you want), it includes some procedural features like loops and conditionals.

- **Provider:** A plugin that enables Terraform to interact with a specific cloud platform or service. In our case, we use the AWS provider to interact with AWS APIs.

- **Resource:** A block of HCL code that defines infrastructure to create in the cloud, like a VPC or EC2 instance. Each resource has a type and configuration parameters.

- **Block:** The core structural container in HCL, wrapped in curly braces (`{}`). Every block has a **block type**, zero or more quoted **labels**, and a **body** containing arguments or nested blocks.

- **Argument:** An input inside a block body that assigns a value to a name using `=` (e.g., `instance_type = "t3.micro"`). An argument name can appear at most once per block.

- **Attribute:** An output value exposed by a resource that can be read and referenced elsewhere (e.g., `aws_instance.web.public_ip`). Every argument can also be read as an attribute, while **computed attributes** (like `id` or `arn`) are generated by the provider only after the resource is created.

- **`terraform` Block:** A top-level block that configures Terraform's own settings.

- **Local Name:** The name you assign to a resource or provider inside your Terraform code (e.g., `"web"` in `resource "aws_instance" "web"`). It is used only by Terraform and is never seen by the cloud provider.

- **Resource Address:** The unique identifier for a resource within a module, written as `<RESOURCE_TYPE>.<LOCAL_NAME>` (e.g., `aws_instance.web`). Terraform uses it for references, plans, and state tracking.

- **Dot Notation:** The syntax used to reference a resource or one of its attributes from another block, formatted as `<RESOURCE_TYPE>.<LOCAL_NAME>.<ATTRIBUTE>` (e.g., `aws_vpc.main.id`).

- **Implicit Dependency:** An automatic execution order created when one resource references an attribute of another resource, ensuring Terraform creates the referenced resource first. Terraform creates and "solves" this dependency chain when creating the execution plan. 

- **Primitive Data Types:** The three basic value types in HCL: `string` (double-quoted text), `number` (integers and floats), and `bool` (`true` or `false`). 