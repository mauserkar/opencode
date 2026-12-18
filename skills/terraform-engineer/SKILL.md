---
name: terraform-engineer
description: Use when implementing infrastructure as code with Terraform across AWS, Azure, GCP, or STACKIT. Invoke for module development (create reusable modules, manage module versioning), state management (migrate backends, import existing resources, resolve state conflicts), provider configuration, multi-environment workflows, and infrastructure testing.
license: MIT
metadata:
  version: "1.2.0"
---

# Skill: terraform-engineer

Design, validate, test, and manage modular infrastructure as code with Terraform / OpenTofu across AWS, Azure, GCP, and STACKIT, including remote state, provider pinning, and declarative state refactoring.

## Prerequisites

- Terraform (`>= 1.11` for native S3 lockfiles/ephemeral values) or OpenTofu CLI, plus `tflint` / `trivy` where configured.
- Explicit user confirmation before running any command that mutates remote state or live cloud resources (`apply`, `import`, `state mv`, `state rm`).

## Procedure

1. **Analyze infrastructure** — Review cloud provider targets, existing modules, backend configuration, and `.terraform.lock.hcl`.
2. **Design modules** — Structure composable modules (`terraform.tf`, `providers.tf`, `main.tf`, `variables.tf`, `locals.tf`, `outputs.tf`) with typed, validated inputs and documented outputs.
3. **Implement state** — Configure encrypted remote backends with native state locking (`use_lockfile = true` on S3, GCS, or Azure Blob).
4. **Secure infrastructure** — Apply least-privilege IAM, encryption, resource tagging, and `sensitive = true` / ephemeral write-only attributes for secrets.
5. **Validate and test** — Run `terraform fmt -recursive`, `terraform validate`, `tflint`, security scans (`trivy config` or `checkov`), and `terraform test` when `.tftest.hcl` suites exist; fix all errors and re-run until clean.
6. **Plan and review** — Run `terraform plan -out=tfplan` and summarize creates, updates, replacements, and deletions.
7. **Approve and apply** — Present the plan summary and wait for explicit user confirmation before executing `terraform apply tfplan`. Never apply destructive changes without explicit acceptance.

### Error Recovery

- **Validation failures (step 5):** Fix reported diagnostics and re-run `terraform fmt` + `terraform validate` until clean.
- **State drift (step 6):** Propose `terraform apply -refresh-only` (never deprecated `terraform refresh`) and declarative `import`, `moved`, or `removed` blocks; obtain user confirmation before mutating state.
- **Provider/auth errors:** Verify credentials and provider constraints, run `terraform init` if lockfiles/plugins changed, then re-plan.
- **Dependency errors:** Resolve unknown-at-plan-time expressions or add explicit `depends_on` only where implicit references do not exist.

### Code Examples

#### Minimal Validated Module

**`main.tf`**

```hcl
resource "aws_s3_bucket" "this" {
  bucket = var.bucket_name
  tags   = var.tags
}
```

**`variables.tf`**

```hcl
variable "bucket_name" {
  description = "Name of the S3 bucket"
  type        = string

  validation {
    condition     = length(var.bucket_name) > 3
    error_message = "bucket_name must be longer than 3 characters."
  }
}

variable "tags" {
  description = "Tags to apply to all resources"
  type        = map(string)
  default     = {}
}
```

**`outputs.tf`**

```hcl
output "bucket_id" {
  description = "ID of the created S3 bucket"
  value       = aws_s3_bucket.this.id
}
```

#### Remote Backend & Provider Version Pinning (`terraform.tf`)

```hcl
terraform {
  required_version = ">= 1.11"

  backend "s3" {
    bucket       = "my-tf-state"
    key          = "env/prod/terraform.tfstate"
    region       = "us-east-1"
    encrypt      = true
    use_lockfile = true
  }

  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = "~> 6.0"
    }
    azurerm = {
      source  = "hashicorp/azurerm"
      version = "~> 5.0"
    }
  }
}
```

#### Declarative State Refactoring & Native Tests

```hcl
moved {
  from = aws_s3_bucket.logs
  to   = module.logging.aws_s3_bucket.this
}

import {
  to = aws_s3_bucket.existing
  id = "my-existing-bucket"
}
```

```hcl
# bucket_unit_test.tftest.hcl
run "rejects_short_bucket_name" {
  command = plan

  variables {
    bucket_name = "abc"
  }

  expect_failures = [var.bucket_name]
}
```

## Reference Guide

Load detailed guidance based on context:

| Topic          | Reference                        | Load When                                                                |
| -------------- | -------------------------------- | ------------------------------------------------------------------------ |
| Modules        | `references/module-patterns.md`  | Creating modules, inputs/outputs, versioning                             |
| State          | `references/state-management.md` | Remote backends (AWS/Azure/GCP/STACKIT), locking, workspaces, migrations |
| Providers      | `references/providers.md`        | AWS/Azure/GCP/STACKIT configuration, authentication                      |
| Testing        | `references/testing.md`          | `terraform test` and mocks, Terratest, policy as code, Trivy, CI         |
| Best Practices | `references/best-practices.md`   | DRY patterns, naming, security, cost tracking                            |

## Rules

### Must Do

- Pin Terraform/OpenTofu and provider versions and commit `.terraform.lock.hcl`.
- Use encrypted remote state with state locking enabled.
- Provide `type`, `description`, and `validation` blocks on module inputs, and `description` on outputs.
- Mark sensitive inputs/outputs `sensitive = true` and keep secrets out of state via secret managers or ephemeral/write-only attributes.
- Prefer `for_each` with stable string keys over index-based `count` for resource collections.
- Run `terraform fmt -recursive` and `terraform validate` before planning.

### Must Not Do

- Hardcode credentials or print raw Terraform state (which stores sensitive values in plaintext) to logs or chat.
- Use unencrypted local state for shared or production environments.
- Commit `.terraform/`, `.tfstate*`, saved `tfplan` binaries, or secret `.tfvars` files.
- Execute `apply`, `destroy`, `import`, or `state` mutations without explicit user approval.
- Use deprecated constructs (`terraform refresh`, `dynamodb_table` S3 lock table on modern versions, `tfsec`, inline security-group rules) in new code.

## Output

1. Module files (`terraform.tf`, `providers.tf`, `main.tf`, `variables.tf`, `outputs.tf`).
2. Remote backend and provider configuration.
3. Example module invocation / `.tfvars` template (placeholders only, no secrets) and `.tftest.hcl` tests.
4. Validation/plan summary and design rationale.
