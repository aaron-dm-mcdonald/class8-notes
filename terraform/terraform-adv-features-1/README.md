# Terraform Outputs, Collections, Data Sources, Explicit Dependencies, and Remote State

Scope: exposing values with `output` blocks, working with list and map collections, reading existing infrastructure with `data` sources, controlling order with `depends_on`, and managing remote state with state CLI commands.

## Table of Contents

- [Outputs](#outputs)
  - [Syntax](#syntax)
  - [Example](#example)
  - [Arguments](#arguments)
  - [Reading Outputs from the CLI](#reading-outputs-from-the-cli)
- [Collection Datatypes (Lists and Maps only)](#collection-datatypes-lists-and-maps-only)
  - [Lists](#lists)
  - [Maps](#maps)
  - [Lists vs. Maps](#lists-vs-maps)
- [Data Sources](#data-sources)
  - [Syntax](#syntax-1)
  - [Example](#example-1)
  - [Referencing Data Sources](#referencing-data-sources)
  - [Resource vs. Data Source](#resource-vs-data-source)
- [Meta-Arguments: Explicit Dependencies](#meta-arguments-explicit-dependencies)
  - [Implicit vs. Explicit Dependencies](#implicit-vs-explicit-dependencies)
  - [Using `depends_on`](#using-depends_on)
  - [Example](#example-2)
  - [Best Practices](#best-practices)
- [Remote State and Additional State CLI Commands](#remote-state-and-additional-state-cli-commands)
  - [Local vs. Remote State](#local-vs-remote-state)
  - [Configuring an S3 Backend](#configuring-an-s3-backend)
  - [Migrating vs. Reconfiguring State](#migrating-vs-reconfiguring-state)
  - [State Locking](#state-locking)
  - [Additional State CLI Commands](#additional-state-cli-commands)
- [Key Terms](#key-terms)

---

## Outputs

Output values expose information about your infrastructure after `terraform apply` finishes. They are commonly used to print useful values (like an EC2 public IP or ALB DNS name) to the terminal, pass data into scripts or CI/CD pipelines, or share attributes between Terraform modules.

By convention, outputs are placed in an `outputs.tf` file.

### Syntax

```hcl
output "<LOCAL_NAME>" {
  value       = <EXPRESSION>
  description = "<OPTIONAL_DESCRIPTION>"
  sensitive   = false
}
```

### Example

```hcl
output "web_public_ip" {
  description = "Public IP address of the web server"
  value       = aws_instance.web.public_ip
}

output "db_password" {
  description = "Master password for the database"
  value       = aws_db_instance.main.password
  sensitive   = true
}
```

### Arguments

| Argument | Required | Description |
|---|---|---|
| `value` | Yes | The expression whose result is returned (usually a resource attribute reference). |
| `description` | No | Human-readable explanation of what the output represents. |
| `sensitive` | No | If `true`, hides the value from CLI output (displays `(sensitive value)`). **Note:** the value is still stored in plain text in the state file. |

### Reading Outputs from the CLI

Outputs are recorded in state only after `terraform apply` runs. Once stored, you can query them at any time:

```bash
# Show all outputs
terraform output

# Show a single output value (with quotes for strings)
terraform output web_public_ip

# Show a raw string without quotes (useful in shell scripts)
terraform output -raw web_public_ip

# Show all outputs as JSON (also reveals sensitive values)
terraform output -json
```

---

## Collection Datatypes (Lists and Maps only)

Collection types group multiple values into a single value. While primitive types hold one `string`, `number`, or `bool`, collections let you store ordered sequences (**lists**) or key-value pairs (**maps**).

### Lists

A **list** is an ordered sequence of values wrapped in square brackets (`[ ]`), separated by commas. Elements are accessed by their zero-based index (`0`, `1`, `2`, ...).

```hcl
availability_zones = ["us-east-1a", "us-east-1b", "us-east-1c"]
cidr_blocks        = ["10.0.1.0/24", "10.0.2.0/24"]
ports              = [80, 443, 8080]
```

**Accessing elements by index:**

```hcl
# First item (index 0) -> "us-east-1a"
availability_zone = ["us-east-1a", "us-east-1b", "us-east-1c"][0]

# Second item (index 1) -> "10.0.2.0/24"
cidr_block = ["10.0.1.0/24", "10.0.2.0/24"][1]
```

- Order matters: `["a", "b"]` is not the same as `["b", "a"]`.
- Duplicate values are allowed.
- In a typed `list(...)`, all elements share the same type (e.g., `list(string)`).

### Maps

A **map** is an unordered collection of key-value pairs wrapped in curly braces (`{ }`). Keys are strings, and values are assigned with `=`.

```hcl
tags = {
  Name        = "web-server"
  Environment = "prod"
  Owner       = "devops"
}

instance_types = {
  dev  = "t3.micro"
  prod = "t3.medium"
}
```

**Accessing values by key:**

```hcl
# Bracket notation (works for any key, including keys with hyphens)
environment = aws_instance.web.tags["Environment"]

# Dot notation (works when the key is a valid identifier)
environment = aws_instance.web.tags.Environment
```

- Keys must be unique within a map.
- Quotes around keys are optional if the key is a valid identifier, but required if it contains hyphens, spaces, or starts with a digit (e.g., `"cost-center" = "eng"`).
- No commas are needed when entries are on separate lines.

### Lists vs. Maps

| Feature | List | Map |
|---|---|---|
| **Delimiters** | `[ ... ]` | `{ ... }` |
| **Structure** | Ordered sequence of values | Unordered `key = value` pairs |
| **Lookup** | By integer index (`list[0]`) | By string key (`map["key"]` or `map.key`) |
| **Common AWS use** | Subnets, AZs, security group IDs, CIDR blocks | `tags`, environment-to-config lookups |

---

## Data Sources

A **data source** allows Terraform to fetch information about existing infrastructure or external resources that were created outside your current Terraform configuration (for example, looking up the latest Amazon Linux AMI or referencing a pre-existing VPC).

Data sources are **read-only**: Terraform queries the provider API during plan/apply, but never creates, modifies, or destroys the underlying resource.

### Syntax

```hcl
data "<PROVIDER_NAME>_<DATA_TYPE>" "<LOCAL_NAME>" {
  <FILTER_OR_QUERY_ARGUMENTS>
}
```

### Example

```hcl
# Look up an existing VPC by tag
data "aws_vpc" "existing" {
  tags = {
    Name = "shared-vpc"
  }
}

# Look up the latest Amazon Linux 2023 AMI
data "aws_ami" "al2023" {
  most_recent = true
  owners      = ["amazon"]

  filter {
    name   = "name"
    values = ["al2023-ami-*-x86_64"]
  }
}

# Use both data sources in a managed resource
resource "aws_instance" "web" {
  ami           = data.aws_ami.al2023.id
  instance_type = "t3.micro"
  subnet_id     = aws_subnet.public.id
}
```

### Referencing Data Sources

Data source references **must** start with the `data.` prefix:

```
data.<DATA_TYPE>.<LOCAL_NAME>.<ATTRIBUTE>
```

```hcl
# Correct
vpc_id = data.aws_vpc.existing.id

# Incorrect (Terraform will look for a resource block instead)
vpc_id = aws_vpc.existing.id
```

### Resource vs. Data Source

| | `resource` Block | `data` Block |
|---|---|---|
| **Action** | Creates, updates, and destroys infrastructure | Reads existing data only (no modifications) |
| **Reference syntax** | `<TYPE>.<NAME>.<ATTR>` | `data.<TYPE>.<NAME>.<ATTR>` |
| **Example** | `aws_vpc.main.id` | `data.aws_vpc.existing.id` |

---

## Meta-Arguments: Explicit Dependencies

A **meta-argument** is a special argument built into Terraform itself rather than defined by a provider. Meta-arguments can be used inside any `resource` block (and some `data` blocks) to change how Terraform plans or applies that block.

### Implicit vs. Explicit Dependencies

- **Implicit dependency (preferred):** Created automatically when one resource references an attribute of another (e.g., `vpc_id = aws_vpc.main.id`). Terraform reads the reference and builds the dependency graph for you.
- **Explicit dependency (`depends_on`):** Manually tells Terraform that one resource must be created *after* (and destroyed *before*) another, even though there is no direct attribute reference between them.

### Using `depends_on`

`depends_on` accepts a **list** of resource or data source addresses (without quotes).

```hcl
depends_on = [
  <RESOURCE_TYPE>.<LOCAL_NAME>,
  data.<DATA_TYPE>.<LOCAL_NAME>,
]
```

### Example

An AWS NAT Gateway requires the VPC's Internet Gateway to be attached before it can function, even though the `aws_nat_gateway` resource does not take an `internet_gateway_id` argument:

```hcl
resource "aws_internet_gateway" "main" {
  vpc_id = aws_vpc.main.id
}

resource "aws_nat_gateway" "main" {
  allocation_id = aws_eip.nat.id
  subnet_id     = aws_subnet.public.id

  # Explicit dependency: no attribute reference exists between NAT GW and IGW,
  # but AWS requires the IGW to exist first.
  depends_on = [aws_internet_gateway.main]
}
```

### Best Practices

- **Use sparingly:** Always prefer implicit dependencies via attribute references whenever possible.
- **Document why:** Add a brief comment explaining the hidden dependency, since it will not be obvious from the resource arguments alone.
- **Be careful on data sources:** Putting `depends_on` on a `data` block forces Terraform to defer reading that data source until `terraform apply`, which can make `terraform plan` output less predictable (`known after apply`).

---

## Remote State and Additional State CLI Commands

Terraform tracks the mapping between your HCL code and real cloud resources in a **state file** (`terraform.tfstate`). By default, state is stored locally on your machine.

### Local vs. Remote State

| Feature | Local State (`terraform.tfstate`) | Remote State (e.g., S3 Backend) |
|---|---|---|
| **Storage location** | Your local working directory | Shared remote storage (S3, GCS, HCP Terraform, etc.) |
| **Team collaboration** | Difficult; easy to overwrite each other's changes | Safe; everyone reads/writes the same source of truth |
| **State locking** | Local process only | Prevents two people or CI jobs from running `apply` at once |
| **Security** | Secrets stored in plain text on disk (risk of committing to Git) | Encrypted at rest and in transit, controlled via IAM |

### Configuring an S3 Backend

Remote state is configured inside the `terraform` block using a `backend` block. Only constant values are allowed (no resource references or expressions).

```hcl
terraform {
  backend "s3" {
    bucket       = "my-terraform-state-bucket"
    key          = "prod/network/terraform.tfstate"
    region       = "us-east-1"
    encrypt      = true
    use_lockfile = true # Native S3 state locking (Terraform 1.10+)
  }
}
```

| Argument | Purpose |
|---|---|
| `bucket` | Name of the pre-existing S3 bucket that stores state. |
| `key` | Path/filename for the state file inside the bucket. |
| `region` | AWS region where the S3 bucket lives. |
| `encrypt` | Sends the server-side encryption header (`AES256` or KMS if `kms_key_id` is set). |
| `use_lockfile` | Enables native S3 lockfiles (`<key>.tflock`) so DynamoDB is not required for locking. |

### Migrating vs. Reconfiguring State

After adding or changing a `backend` block, you must re-run `terraform init` with one of two flags:

| Flag | What it does | When to use |
|---|---|---|
| `terraform init -migrate-state` | Copies your existing state to the new backend (prompts for `yes`). | Moving a local `terraform.tfstate` into S3 for the first time, or moving state to a new bucket/key. |
| `terraform init -reconfigure` | Ignores existing local state and connects directly to the new backend as-is. | Updating backend settings (like adding `use_lockfile = true`) or connecting to a remote state that already exists. |

After migrating local state to S3 and verifying with `terraform plan`, delete the leftover local `terraform.tfstate` and `terraform.tfstate.backup` files from your project root (do **not** delete `.terraform/terraform.tfstate`, which stores your backend pointer).

### State Locking

When `use_lockfile = true` is enabled on an S3 backend:

1. Before running a write operation (`plan`, `apply`, `destroy`), Terraform creates a `<key>.tflock` file in S3.
2. If another user or pipeline tries to modify state at the same time, Terraform fails immediately with `Error acquiring the state lock`.
3. Once the operation finishes, Terraform automatically deletes the `.tflock` file.

### Additional State CLI Commands

Never edit the state JSON file by hand. Use `terraform state` subcommands instead:

| Command | Purpose |
|---|---|
| `terraform state list` | Lists the resource addresses of every resource currently tracked in state. |
| `terraform state show <ADDRESS>` | Prints all stored attributes of a single resource in state (e.g., `terraform state show aws_vpc.main`). |
| `terraform state mv <SOURCE> <DEST>` | Renames a resource in state or moves it into a module without destroying and recreating it in the cloud. |
| `terraform state rm <ADDRESS>` | Removes a resource from Terraform state without destroying the real cloud resource (Terraform stops managing it). |
| `terraform state pull` | Downloads and prints the current remote state JSON to stdout (useful for backups: `terraform state pull > backup.tfstate`). |
| `terraform force-unlock <LOCK_ID>` | Manually clears a stuck state lock (only use if a prior run crashed and you are certain no one else is running Terraform). |

---

## Key Terms

- **Output Value (`output` Block):** A block that exports values from a Terraform configuration to the CLI, external scripts, or parent modules after `terraform apply`.

- **Collection Data Types:** Types that group multiple values together. The two primary collections are **lists** (ordered, index-addressed sequences in `[ ]`) and **maps** (unordered `key = value` pairs in `{ }`).

- **Data Source (`data` Block):** A read-only block that queries a provider API to fetch attributes of existing or external infrastructure without managing its lifecycle. Referenced with the `data.` prefix.

- **Meta-Argument:** A built-in Terraform argument (such as `depends_on`) available across all resource blocks to control Terraform's own behavior rather than cloud resource settings.

- **Explicit Dependency (`depends_on`):** A meta-argument that manually enforces creation and destruction order between resources when no direct attribute reference exists between them.

- **Remote State:** Storing the Terraform state file in a shared remote backend (like Amazon S3) instead of a local file, enabling team collaboration, encryption, and state locking.

- **Backend:** The configuration inside the `terraform` block that defines where state is stored and how operations like state locking are performed.

- **State Locking:** A mechanism (such as S3's `.tflock` file) that prevents concurrent Terraform runs from writing to the same state file at the same time and corrupting it.