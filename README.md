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
- Azure gets the same treatment: `mess/azure.sh`, an `aztfexport` first pass, and a refactor onto `azure/network` and `azure/secure-storage`. That part is in progress.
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

## Cost and teardown

The environment costs a few cents an hour: one `t4g.nano` instance, flow logs, and no NAT gateway. To remove it before the refactor is applied, run `mess/aws.sh --destroy`. After that, run `terraform destroy` in `02-refactored/aws`.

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
