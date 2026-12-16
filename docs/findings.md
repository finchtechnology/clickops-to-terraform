# Findings

What we found in the console-built environments, what the import produced, what we fixed, and what drift detection caught. Both clouds were built with the `mess/` scripts, imported, refactored onto the [module library](https://github.com/finchtechnology/terraform-modules-aws-azure) at `1.0.0`, and deployed, each in a single 4-hour sandbox session (2026-12-16).

## Results at a glance

| | AWS | Azure |
| --- | --- | --- |
| Resources built by hand | 15 (VPC, gateway, 2 subnets, route table and associations, security group, bucket and public access block, role, inline policy, attachment, instance profile, instance) | 9 (VNet, 2 subnets, NSG, 2 NSG rules, NSG association, storage account, container) |
| First import tool | `import` blocks plus `terraform plan -generate-config-out` | `aztfexport resource` on a list of IDs |
| Refactored plan | 16 to import, 15 to add, 12 to change, **0 to destroy** | 9 to import, 2 to add, 8 to change, **0 to destroy** |
| Applied by | The pipeline, after an approval in the `sandbox` environment | Terraform run locally (see the README for why) |
| Drift test | SSH from `0.0.0.0/0` added in the console: issue #7 opened, re-apply, closed | SSH rule switched back to Allow in the portal: issue #11 opened, re-apply, closed |

Nothing was replaced. Every resource kept its ID, so nothing that depended on it (an instance's IP, a bucket's data, a storage account's name) changed.

## What we found

### AWS

| Finding | Why it matters | Fixed how |
| --- | --- | --- |
| Security group allows SSH (22) and HTTP (80) from `0.0.0.0/0`, and all traffic out | Anyone on the internet can try to log in, and a compromised instance can reach anything | SSH removed (the instance is reached through SSM), HTTP from the VPC only, egress limited to 443 |
| Instance role has `s3:*` on `*` | The instance can read or delete every bucket in the account | List, get, put and delete on its own bucket only |
| Instance allows IMDSv1 | A server-side request forgery bug can read the role's credentials | IMDSv2 required |
| Bucket's public access block is off, no versioning | One wrong policy or ACL makes data public, and a delete is permanent | Public access block on, versioning, TLS-only bucket policy, lifecycle rule |
| Subnets give every new instance a public IP | Anything launched there is on the internet by default | Off |
| No flow logs, default security group left open | No record of traffic, and the default group allows traffic between its members | Flow logs to CloudWatch, default security group with no rules |
| No tags anywhere | Nobody can tell what a resource is for, who owns it, or whether code manages it | `environment`, `managed_by = Terraform`, `project` on everything through `default_tags` |
| Root volume not encrypted | Snapshots and the disk itself are unencrypted at rest | **Not fixed in place**: encryption can only be set when a volume is created, so it needs a planned replacement of the instance. Left as a recorded finding |

### Azure

| Finding | Why it matters | Fixed how |
| --- | --- | --- |
| App subnet NSG allows SSH (22) and HTTP (80) from `Internet` | Same as AWS: open to login attempts from anywhere | SSH rule set to Deny, HTTP from `VirtualNetwork` only |
| Data subnet has no NSG | Nothing filters traffic into it | NSG added and associated |
| Storage account allows anonymous access, and the `data` container is readable by anyone | Anyone with the URL can read the data | Anonymous access off, container private |
| Storage account open to all networks, with account keys enabled | A leaked key works from anywhere, and keys don't expire | No public network access, Entra ID only (keys off) |
| No blob versioning or soft delete | A delete or overwrite is permanent | Both on |
| No tags anywhere | Same as AWS | Same tags as AWS |

## What the import produced

The raw output is committed as generated in [`01-imported-raw/`](../01-imported-raw), with account and subscription IDs replaced by zeros.

- **AWS.** Terraform 1.17.3 wrote every attribute from state into `generated.tf`, read-only ones included (`arn`, `id`, `owner_id`, `unique_id`), and empty strings for every unset value. The throwaway plan over it reports dozens of errors ("Value for unconfigurable attribute", "Conflicting configuration arguments"). It is a complete record of what exists, not code you can apply.
- **Azure.** `aztfexport` writes only the attributes that differ from the provider's defaults, so its output is short and close to plannable. It names every resource `res-1`, `res-2`, and pins the provider to the version it was built with.

In both clouds the useful part of the import is the list of IDs and the settings it reveals. The refactored code is written against the modules, not edited from the generated files.

Two identifiers the first redaction pass missed are worth knowing about, because the AWS account ID can be decoded from both: IAM unique IDs (`AROA...` on roles, `AIPA...` on instance profiles) and the S3 canonical user ID in a bucket's ACL grant. [`scripts/redact.sh`](../scripts/redact.sh) and [`scripts/check-ids.sh`](../scripts/check-ids.sh) handle both now.

## Before and after

The same security group, as imported and as refactored:

```hcl
# 01-imported-raw/aws/generated.tf (trimmed)
resource "aws_security_group" "app" {
  description = "app server"
  ingress = [{
    cidr_blocks = ["0.0.0.0/0"]
    from_port   = 22
    protocol    = "tcp"
    to_port     = 22
    }, {
    cidr_blocks = ["0.0.0.0/0"]
    from_port   = 80
    protocol    = "tcp"
    to_port     = 80
  }]
  egress = [{
    cidr_blocks = ["0.0.0.0/0"]
    from_port   = 0
    protocol    = "-1"
    to_port     = 0
  }]
  tags = {}
}
```

```hcl
# 02-refactored/aws/main.tf
resource "aws_security_group" "app" {
  name        = "clickops-app"
  description = "app server"
  vpc_id      = module.network.vpc_id

  ingress {
    description = "HTTP from inside the VPC"
    protocol    = "tcp"
    from_port   = 80
    to_port     = 80
    cidr_blocks = [module.network.vpc_cidr_block]
  }

  egress {
    description = "HTTPS out (SSM, package repositories)"
    protocol    = "tcp"
    from_port   = 443
    to_port     = 443
    cidr_blocks = ["0.0.0.0/0"]
  }

  tags = { Name = "clickops-app" }
}
```

The Azure NSG rule for SSH:

```hcl
# 01-imported-raw/azure/main.tf
resource "azurerm_network_security_rule" "res-2" {
  access                 = "Allow"
  destination_port_range = "22"
  direction              = "Inbound"
  name                   = "SSH"
  priority               = 300
  protocol               = "Tcp"
  source_address_prefix  = "Internet"
  # ...
}
```

```hcl
# 02-refactored/azure/main.tf (passed to the azure/network module)
{
  name                    = "SSH"
  priority                = 300
  direction               = "Inbound"
  access                  = "Deny"
  protocol                = "Tcp"
  source_address_prefix   = "Internet"
  destination_port_ranges = ["22"]
}
```

## What we kept as the console left it

Some settings can't change without replacing the resource, and a replacement during an import is the riskiest thing that can happen. The refactor keeps them and says why in a comment:

- The security group's name and its description ("app server").
- The instance's AMI and its unencrypted root volume (see above).
- The bucket and storage account names, and the Azure NSG rule names and priorities.

## What drift detection caught

After each apply, a clean drift check came first. Then we made the change a person in a hurry would make:

- **AWS:** added SSH from `0.0.0.0/0` back to the security group in the console. The next `drift` run exited with code 2 and opened an issue with the plan (1 to change), redacted. Running the apply again removed the rule, and the next run closed the issue.
- **Azure:** switched the SSH rule back to Allow in the portal. `scripts/drift-azure.sh` opened the same kind of issue. A local `terraform apply` set it back to Deny, and the next run closed it.

In a long-lived account the AWS check runs every morning, so a console change is caught within a day instead of at the next audit.
