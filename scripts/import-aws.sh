#!/usr/bin/env bash
# Finds the AWS environment that mess/aws.sh built and gets it ready for Terraform:
#
#   1. 01-imported-raw/aws: import blocks plus the config Terraform generates for them
#      (terraform plan -generate-config-out), with account IDs redacted. Committed as generated, as
#      the "before".
#   2. 02-refactored/aws: imports.tf (the same resources, imported into the module-based code) and
#      session.auto.tfvars (this sandbox's bucket name, AMI and zones). Both change every session.
#
# Nothing is applied: the raw plan runs with a throwaway local state. Needs sandbox credentials in
# the environment, the AWS CLI v2, Terraform and perl. Runs on macOS bash 3.2.
set -euo pipefail

export AWS_REGION="${AWS_REGION:-us-east-1}"
export AWS_PAGER=""

root="$(cd "$(dirname "$0")/.." && pwd)"
raw="${root}/01-imported-raw/aws"
refactored="${root}/02-refactored/aws"

VPC_CIDR="10.20.0.0/16"
SG_NAME="clickops-app"
ROLE_NAME="clickops-app-role"
PROFILE_NAME="clickops-app-profile"
INLINE_POLICY="clickops-app-s3"
SSM_POLICY_ARN="arn:aws:iam::aws:policy/AmazonSSMManagedInstanceCore"
BUCKET_PREFIX="finch-clickops-"

log() { printf '%s\n' "$*" >&2; }
die() {
  log "$*"
  exit 1
}

# One value from the AWS CLI; fails when there is none.
one() {
  local value
  value="$("$@")"
  case "$value" in
    "" | None) die "Not found: ${*}. Did mess/aws.sh run in this sandbox?" ;;
  esac
  printf '%s' "$value"
}

log "Finding the mess"
vpc="$(one aws ec2 describe-vpcs --filters "Name=cidr-block,Values=${VPC_CIDR}" --query 'Vpcs[0].VpcId' --output text)"
igw="$(one aws ec2 describe-internet-gateways --filters "Name=attachment.vpc-id,Values=${vpc}" \
  --query 'InternetGateways[0].InternetGatewayId' --output text)"
rtb="$(one aws ec2 describe-route-tables --filters "Name=vpc-id,Values=${vpc}" "Name=route.gateway-id,Values=${igw}" \
  --query 'RouteTables[0].RouteTableId' --output text)"
zone_a="$(one aws ec2 describe-subnets --filters "Name=vpc-id,Values=${vpc}" Name=cidr-block,Values=10.20.0.0/24 \
  --query 'Subnets[0].AvailabilityZone' --output text)"
subnet_a="$(one aws ec2 describe-subnets --filters "Name=vpc-id,Values=${vpc}" Name=cidr-block,Values=10.20.0.0/24 \
  --query 'Subnets[0].SubnetId' --output text)"
zone_b="$(one aws ec2 describe-subnets --filters "Name=vpc-id,Values=${vpc}" Name=cidr-block,Values=10.20.1.0/24 \
  --query 'Subnets[0].AvailabilityZone' --output text)"
subnet_b="$(one aws ec2 describe-subnets --filters "Name=vpc-id,Values=${vpc}" Name=cidr-block,Values=10.20.1.0/24 \
  --query 'Subnets[0].SubnetId' --output text)"
sg="$(one aws ec2 describe-security-groups --filters "Name=vpc-id,Values=${vpc}" "Name=group-name,Values=${SG_NAME}" \
  --query 'SecurityGroups[0].GroupId' --output text)"
instance="$(one aws ec2 describe-instances --filters "Name=vpc-id,Values=${vpc}" Name=instance-state-name,Values=running \
  --query 'Reservations[0].Instances[0].InstanceId' --output text)"
ami="$(one aws ec2 describe-instances --instance-ids "$instance" --query 'Reservations[0].Instances[0].ImageId' --output text)"
bucket="$(one aws s3api list-buckets --query "Buckets[?starts_with(Name, '${BUCKET_PREFIX}')].Name | [0]" --output text)"
one aws iam get-role --role-name "$ROLE_NAME" --query Role.RoleName --output text > /dev/null
one aws iam get-instance-profile --instance-profile-name "$PROFILE_NAME" --query InstanceProfile.InstanceProfileName --output text > /dev/null

# Zones in the order aws/network uses them (sorted), so subnet a is the first.
if [ "$(printf '%s\n%s\n' "$zone_a" "$zone_b" | sort | head -n 1)" != "$zone_a" ]; then
  die "Expected ${zone_a} to sort before ${zone_b}; was the mess built by mess/aws.sh?"
fi

log "Writing ${raw#"${root}"/}"
mkdir -p "$raw"
cat > "${raw}/versions.tf" <<HCL
# Throwaway config for the raw import: only used to generate generated.tf, never applied.
terraform {
  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = "~> 6.0"
    }
  }
}

provider "aws" {
  region = "${AWS_REGION}"
}
HCL

cat > "${raw}/imports.tf" <<HCL
# Written by scripts/import-aws.sh: one import block per resource the console built. The names are
# what an engineer would pick on day one; the generated config for them is in generated.tf.

import {
  to = aws_vpc.main
  id = "${vpc}"
}

import {
  to = aws_internet_gateway.main
  id = "${igw}"
}

import {
  to = aws_subnet.public_a
  id = "${subnet_a}"
}

import {
  to = aws_subnet.public_b
  id = "${subnet_b}"
}

import {
  to = aws_route_table.public
  id = "${rtb}"
}

import {
  to = aws_route_table_association.public_a
  id = "${subnet_a}/${rtb}"
}

import {
  to = aws_route_table_association.public_b
  id = "${subnet_b}/${rtb}"
}

import {
  to = aws_security_group.app
  id = "${sg}"
}

import {
  to = aws_s3_bucket.data
  id = "${bucket}"
}

import {
  to = aws_s3_bucket_public_access_block.data
  id = "${bucket}"
}

import {
  to = aws_iam_role.app
  id = "${ROLE_NAME}"
}

import {
  to = aws_iam_role_policy.app_s3
  id = "${ROLE_NAME}:${INLINE_POLICY}"
}

import {
  to = aws_iam_role_policy_attachment.app_ssm
  id = "${ROLE_NAME}/${SSM_POLICY_ARN}"
}

import {
  to = aws_iam_instance_profile.app
  id = "${PROFILE_NAME}"
}

import {
  to = aws_instance.app
  id = "${instance}"
}
HCL

log "Generating config (terraform plan -generate-config-out)"
rm -f "${raw}/generated.tf"
terraform -chdir="$raw" init -input=false -no-color > /dev/null
# Generated config often needs hand edits before it plans cleanly (that is the point of the
# refactor), so a failed plan here is reported, not fatal, as long as generated.tf was written.
if ! terraform -chdir="$raw" plan -input=false -no-color -lock=false -generate-config-out=generated.tf > "${raw}/.plan.log" 2>&1; then
  log "The raw plan reported errors (expected for some generated attributes); see ${raw#"${root}"/}/.plan.log"
fi
[ -f "${raw}/generated.tf" ] || die "terraform wrote no generated.tf; see ${raw}/.plan.log"
rm -rf "${raw}/.terraform" "${raw}/.terraform.lock.hcl" "${raw}/terraform.tfstate"
"${root}/scripts/redact.sh" "${raw}/generated.tf" "${raw}/imports.tf" "${raw}/.plan.log" > /dev/null

log "Writing ${refactored#"${root}"/}/imports.tf and session.auto.tfvars"
cat > "${refactored}/session.auto.tfvars" <<HCL
# Written by scripts/import-aws.sh for one sandbox session: values the console picked.
bucket_name        = "${bucket}"
ami_id             = "${ami}"
availability_zones = ["${zone_a}", "${zone_b}"]
HCL

cat > "${refactored}/imports.tf" <<HCL
# Written by scripts/import-aws.sh for one sandbox session: the console-built resources, imported
# straight into the module-based code. Anything the modules need that the console never built
# (private subnets, flow logs, bucket versioning and policy) is created instead.

import {
  to = module.network.aws_vpc.this
  id = "${vpc}"
}

import {
  to = module.network.aws_internet_gateway.this
  id = "${igw}"
}

import {
  to = module.network.aws_subnet.public["${zone_a}"]
  id = "${subnet_a}"
}

import {
  to = module.network.aws_subnet.public["${zone_b}"]
  id = "${subnet_b}"
}

import {
  to = module.network.aws_route_table.public
  id = "${rtb}"
}

import {
  to = module.network.aws_route.public_internet
  id = "${rtb}_0.0.0.0/0"
}

import {
  to = module.network.aws_route_table_association.public["${zone_a}"]
  id = "${subnet_a}/${rtb}"
}

import {
  to = module.network.aws_route_table_association.public["${zone_b}"]
  id = "${subnet_b}/${rtb}"
}

import {
  to = aws_security_group.app
  id = "${sg}"
}

import {
  to = module.data_bucket.aws_s3_bucket.this
  id = "${bucket}"
}

import {
  to = module.data_bucket.aws_s3_bucket_public_access_block.this
  id = "${bucket}"
}

import {
  to = aws_iam_role.app
  id = "${ROLE_NAME}"
}

import {
  to = aws_iam_role_policy.app_s3
  id = "${ROLE_NAME}:${INLINE_POLICY}"
}

import {
  to = aws_iam_role_policy_attachment.app_ssm
  id = "${ROLE_NAME}/${SSM_POLICY_ARN}"
}

import {
  to = aws_iam_instance_profile.app
  id = "${PROFILE_NAME}"
}

import {
  to = aws_instance.app
  id = "${instance}"
}
HCL

terraform fmt "$raw" "$refactored" > /dev/null
"${root}/scripts/check-ids.sh" "${raw}"/*.tf "${refactored}"/*.tf "${refactored}/session.auto.tfvars"
log ""
log "Done. Review 01-imported-raw/aws/generated.tf, then commit both folders on a branch and open a PR."
