# clickops-to-terraform

Takes AWS and Azure infrastructure built by hand in the console, imports it into Terraform, moves it onto tested modules, fixes what the import turns up, and checks for drift on a schedule.

> Work in progress. This README is filled in as each part lands.

## Problem

> "Our infrastructure was built in the console. Nobody's sure what's running or why."

## What it does

- `mess/aws.sh` builds a small AWS environment the way the console often leaves one: a VPC whose subnets hand out public IPs, a security group with SSH and HTTP open to the internet, a bucket with its public access block turned off, an instance role with `s3:*` on every bucket, and an instance that still allows IMDSv1. Nothing is tagged.
- `scripts/import-aws.sh` finds those resources and writes Terraform `import` blocks for them. It runs `terraform plan -generate-config-out` to write the raw config into `01-imported-raw/aws`, the "before". It also writes the same imports for the refactored code into `02-refactored/aws/imports.tf`.
- `02-refactored/aws` is the "after". It manages the same resources through the [module library](https://github.com/finchtechnology/terraform-modules-aws-azure) (`aws/network` and `aws/secure-bucket` at `1.0.0`), with every finding fixed in code: no SSH from the internet, HTTP limited to the VPC, the public access block back on, versioning and a TLS-only bucket policy, the role scoped to its own bucket, IMDSv2 required, flow logs on, and tags everywhere. The import plan shows imports and in-place changes, never a replacement.
- Pull requests get the plan as a comment and merges apply behind an approval, through the shared workflows in [infra-pipelines](https://github.com/finchtechnology/infra-pipelines).
- `drift.yml` runs `terraform plan -detailed-exitcode` on a schedule or by hand. When the cloud no longer matches the code, it opens a GitHub issue, and it closes the issue once they match again.
- `mess/azure.sh` builds the Azure version in an existing resource group: a VNet whose app subnet has an NSG allowing SSH and HTTP from the internet, a data subnet with no NSG at all, and a storage account that allows anonymous access, is open to every network, uses account keys and has a container anyone can read. Nothing is tagged.
- `scripts/import-azure.sh` runs an `aztfexport` first pass over the resource group into `01-imported-raw/azure`, the "before". `02-refactored/azure` is the "after", on `azure/network` and `azure/secure-storage` at `1.0.0`. The SSH rule now denies, HTTP only comes from inside the VNet, the data subnet gets an NSG, and storage has no public endpoint, no anonymous access, Entra ID only, versioning and soft delete. Its `imports.tf` builds every resource ID from variables, so no subscription ID is ever committed.
- On Azure, plans, applies and the drift check (`scripts/drift-azure.sh`) run locally, because a sandbox subscription's GitHub identity can't be granted roles. CI runs the same checks as for AWS. Drift opens and closes the same kind of issue.
- `scripts/redact.sh` replaces account, subscription and tenant IDs with placeholders before anything is committed or posted. `scripts/check-ids.sh` fails CI if one gets through.

## How to run it (AWS)

You need an AWS account you can throw away, the AWS CLI v2, Terraform 1.17 or later, and credentials in the environment. The pipeline also needs a GitHub OIDC plan role and apply role, an S3 state bucket, and the repo variables `AWS_PLAN_ROLE_ARN`, `AWS_ROLE_ARN`, `TF_STATE_BUCKET` and `SANDBOX_EXPIRES`. See [infra-pipelines/docs/oidc-setup.md](https://github.com/finchtechnology/infra-pipelines/blob/main/docs/oidc-setup.md).

```bash
mess/aws.sh                 # build the console-style environment
scripts/import-aws.sh       # find it, generate raw config, write imports for the refactor
git switch -c import-aws && git add 01-imported-raw 02-refactored && git commit -m "Import the AWS environment"
```

Open a pull request: the plan comment lists the imports and the fixes. Merge it and approve the apply. To see drift detection, change the security group in the console and run the `drift` workflow from the Actions tab.

The mocked tests run without an account: `cd 02-refactored/aws && terraform init -backend=false && terraform test`.

## How to run it (Azure)

You need a subscription you can throw away with a resource group in it, the Azure CLI (signed in with `az login`), [aztfexport](https://github.com/Azure/aztfexport), Terraform 1.17 or later, and the GitHub CLI for the drift issue. If the account can see more than one resource group, set `AZURE_RESOURCE_GROUP`.

```bash
mess/azure.sh                 # build the portal-style environment
scripts/import-azure.sh       # aztfexport first pass, plus the session's names for the refactor
export TF_VAR_subscription_id="$(az account show --query id --output tsv)"   # never committed
cd 02-refactored/azure && terraform init && terraform plan && terraform apply
```

The plan lists the imports and the fixes. To see drift detection, change the NSG in the portal, then run `scripts/drift-azure.sh` from the repo root.

The mocked tests run without a subscription: `cd 02-refactored/azure && terraform init && terraform test`.

## Cost and teardown

On AWS the environment costs a few cents an hour: one `t4g.nano` instance, flow logs, and no NAT gateway. On Azure it is a VNet with no gateways and one LRS storage account, which costs next to nothing. To remove either one before the refactor is applied, run `mess/aws.sh --destroy` or `mess/azure.sh --destroy`. After that, run `terraform destroy` in `02-refactored/aws` or `02-refactored/azure`.

## Layout

| Folder | What's in it |
| --- | --- |
| `mess/` | Scripts that build the console-style environment in each cloud |
| `01-imported-raw/` | The config Terraform generates on import, committed as generated (IDs replaced with zeros): the "before" |
| `02-refactored/` | The same resources on the module library with the findings fixed: the "after" |
| `scripts/` | Import helpers, `redact.sh` and `check-ids.sh` |

## Status

Reference implementation, built in a sandbox.

---

Built in a sandbox. Want this in your environment? Finch delivers it as a fixed-scope project. [finchtechsolutions.com](https://finchtechsolutions.com)
