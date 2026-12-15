# clickops-to-terraform

Takes AWS and Azure infrastructure built by hand in the console, imports it into Terraform, moves it onto tested modules, fixes what the import turns up, and checks for drift on a schedule.

> Work in progress. This README is filled in as each part lands.

## Problem

> "Our infrastructure was built in the console. Nobody's sure what's running or why."

## Layout

| Folder | What's in it |
| --- | --- |
| `mess/` | Scripts that build an intentionally messy environment in each cloud, the way it often looks after years of console changes |
| `01-imported-raw/` | The code Terraform generates on import, committed as generated (account and subscription IDs replaced with zeros) for the before and after |
| `02-refactored/` | The same resources on the [module library](https://github.com/finchtechnology/terraform-modules-aws-azure), with the findings fixed |
| `scripts/` | Import helpers, `redact.sh` (replaces account, subscription and tenant IDs with placeholders) and `check-ids.sh` (fails CI if one gets through) |

## Status

Reference implementation, built in a sandbox.

---

Built in a sandbox. Want this in your environment? Finch delivers it as a fixed-scope project. [finchtechsolutions.com](https://finchtechsolutions.com)
