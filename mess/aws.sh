#!/usr/bin/env bash
# Builds the "ClickOps" AWS environment this repo imports: the kind of setup that grows from console
# clicks. Everything is untagged and a few things are wrong on purpose (see the list below), so the
# import and refactor have something real to find and fix.
#
#   VPC 10.20.0.0/16, internet gateway, two public subnets that hand out public IPs, one route table
#   Security group clickops-app: SSH and HTTP open to the internet
#   S3 bucket finch-clickops-<random>: public access block turned off, no versioning
#   IAM role clickops-app-role: SSM managed policy plus an inline s3:* on every bucket
#   EC2 instance (t4g.nano, Amazon Linux 2023): IMDSv1 allowed, unencrypted root volume
#
# Shaped so the module library can adopt it without replacing anything: the CIDRs match what
# aws/network computes for 10.20.0.0/16 in the region's first two zones.
#
# Usage: mess/aws.sh            build it (sandbox credentials in the environment)
#        mess/aws.sh --destroy  remove it (only before the refactor is applied; after that, use
#                               terraform destroy in 02-refactored/aws)
# Needs the AWS CLI v2. Runs on macOS bash 3.2.
set -euo pipefail

export AWS_REGION="${AWS_REGION:-us-east-1}"
export AWS_PAGER=""

VPC_CIDR="10.20.0.0/16"
SUBNET_CIDRS="10.20.0.0/24 10.20.1.0/24"
SG_NAME="clickops-app"
SG_DESCRIPTION="app server"
ROLE_NAME="clickops-app-role"
PROFILE_NAME="clickops-app-profile"
INLINE_POLICY="clickops-app-s3"
BUCKET_PREFIX="finch-clickops-"
AMI_PARAMETER="/aws/service/ami-amazon-linux-latest/al2023-ami-kernel-default-arm64"

log() { printf '%s\n' "$*" >&2; }

vpc_id() {
  aws ec2 describe-vpcs --filters "Name=cidr-block,Values=${VPC_CIDR}" \
    --query 'Vpcs[0].VpcId' --output text
}

bucket_name() {
  aws s3api list-buckets --query "Buckets[?starts_with(Name, '${BUCKET_PREFIX}')].Name | [0]" --output text
}

build() {
  if [ "$(vpc_id)" != "None" ]; then
    log "A VPC with ${VPC_CIDR} already exists; run mess/aws.sh --destroy first."
    exit 1
  fi

  log "VPC and internet gateway"
  local vpc igw rtb
  vpc="$(aws ec2 create-vpc --cidr-block "$VPC_CIDR" --query Vpc.VpcId --output text)"
  aws ec2 wait vpc-available --vpc-ids "$vpc"
  igw="$(aws ec2 create-internet-gateway --query InternetGateway.InternetGatewayId --output text)"
  aws ec2 attach-internet-gateway --internet-gateway-id "$igw" --vpc-id "$vpc"

  log "Public subnets and route table"
  rtb="$(aws ec2 create-route-table --vpc-id "$vpc" --query RouteTable.RouteTableId --output text)"
  aws ec2 create-route --route-table-id "$rtb" --destination-cidr-block 0.0.0.0/0 --gateway-id "$igw" > /dev/null
  # The same zones aws/network picks: the first two, sorted, that need no opt-in.
  local zones zone subnet first_subnet="" i=1
  zones="$(aws ec2 describe-availability-zones \
    --filters Name=opt-in-status,Values=opt-in-not-required Name=state,Values=available \
    --query 'sort(AvailabilityZones[].ZoneName)[0:2]' --output text)"
  for cidr in $SUBNET_CIDRS; do
    zone="$(printf '%s\n' "$zones" | tr '\t' '\n' | sed -n "${i}p")"
    subnet="$(aws ec2 create-subnet --vpc-id "$vpc" --cidr-block "$cidr" --availability-zone "$zone" \
      --query Subnet.SubnetId --output text)"
    aws ec2 modify-subnet-attribute --subnet-id "$subnet" --map-public-ip-on-launch
    aws ec2 associate-route-table --route-table-id "$rtb" --subnet-id "$subnet" > /dev/null
    [ -n "$first_subnet" ] || first_subnet="$subnet"
    i=$((i + 1))
  done

  log "Security group ${SG_NAME} (SSH and HTTP from anywhere)"
  local sg
  sg="$(aws ec2 create-security-group --group-name "$SG_NAME" --description "$SG_DESCRIPTION" \
    --vpc-id "$vpc" --query GroupId --output text)"
  aws ec2 authorize-security-group-ingress --group-id "$sg" --ip-permissions \
    'IpProtocol=tcp,FromPort=22,ToPort=22,IpRanges=[{CidrIp=0.0.0.0/0}]' \
    'IpProtocol=tcp,FromPort=80,ToPort=80,IpRanges=[{CidrIp=0.0.0.0/0}]' > /dev/null

  local bucket
  bucket="${BUCKET_PREFIX}$(od -An -N4 -tx1 /dev/urandom | tr -d ' \n')"
  log "S3 bucket ${bucket} (public access block off, no versioning)"
  aws s3api create-bucket --bucket "$bucket" > /dev/null
  aws s3api put-public-access-block --bucket "$bucket" --public-access-block-configuration \
    BlockPublicAcls=false,IgnorePublicAcls=false,BlockPublicPolicy=false,RestrictPublicBuckets=false

  log "IAM role ${ROLE_NAME} and instance profile"
  aws iam create-role --role-name "$ROLE_NAME" --assume-role-policy-document \
    '{"Version":"2012-10-17","Statement":[{"Effect":"Allow","Principal":{"Service":"ec2.amazonaws.com"},"Action":"sts:AssumeRole"}]}' > /dev/null
  aws iam attach-role-policy --role-name "$ROLE_NAME" \
    --policy-arn arn:aws:iam::aws:policy/AmazonSSMManagedInstanceCore
  aws iam put-role-policy --role-name "$ROLE_NAME" --policy-name "$INLINE_POLICY" --policy-document \
    '{"Version":"2012-10-17","Statement":[{"Effect":"Allow","Action":"s3:*","Resource":"*"}]}'
  aws iam create-instance-profile --instance-profile-name "$PROFILE_NAME" > /dev/null
  aws iam add-role-to-instance-profile --instance-profile-name "$PROFILE_NAME" --role-name "$ROLE_NAME"

  log "EC2 instance (IMDSv1 allowed, no public IP)"
  local ami instance="" tries=0
  ami="$(aws ssm get-parameter --name "$AMI_PARAMETER" --query Parameter.Value --output text)"
  # A new instance profile takes a few seconds to become usable.
  while [ -z "$instance" ]; do
    instance="$(aws ec2 run-instances --image-id "$ami" --instance-type t4g.nano \
      --network-interfaces "DeviceIndex=0,SubnetId=${first_subnet},Groups=${sg},AssociatePublicIpAddress=false" \
      --iam-instance-profile "Name=${PROFILE_NAME}" \
      --metadata-options HttpTokens=optional,HttpEndpoint=enabled \
      --query 'Instances[0].InstanceId' --output text 2> /dev/null || true)"
    if [ -z "$instance" ]; then
      tries=$((tries + 1))
      [ "$tries" -lt 12 ] || { log "run-instances kept failing; check the instance profile."; exit 1; }
      sleep 5
    fi
  done
  aws ec2 wait instance-running --instance-ids "$instance"

  log ""
  log "Built. Nothing is tagged. Next: scripts/import-aws.sh"
  log "  VPC ${vpc}, security group ${sg}, instance ${instance}, bucket ${bucket}"
}

destroy() {
  local vpc bucket
  vpc="$(vpc_id)"
  bucket="$(bucket_name)"

  if [ "$vpc" != "None" ]; then
    local instances
    instances="$(aws ec2 describe-instances \
      --filters "Name=vpc-id,Values=${vpc}" "Name=instance-state-name,Values=pending,running,stopping,stopped" \
      --query 'Reservations[].Instances[].InstanceId' --output text)"
    if [ -n "$instances" ]; then
      log "Terminating ${instances}"
      # shellcheck disable=SC2086 # one ID per word
      aws ec2 terminate-instances --instance-ids $instances > /dev/null
      # shellcheck disable=SC2086
      aws ec2 wait instance-terminated --instance-ids $instances
    fi
  fi

  log "IAM role and instance profile"
  aws iam remove-role-from-instance-profile --instance-profile-name "$PROFILE_NAME" --role-name "$ROLE_NAME" 2> /dev/null || true
  aws iam delete-instance-profile --instance-profile-name "$PROFILE_NAME" 2> /dev/null || true
  aws iam detach-role-policy --role-name "$ROLE_NAME" \
    --policy-arn arn:aws:iam::aws:policy/AmazonSSMManagedInstanceCore 2> /dev/null || true
  aws iam delete-role-policy --role-name "$ROLE_NAME" --policy-name "$INLINE_POLICY" 2> /dev/null || true
  aws iam delete-role --role-name "$ROLE_NAME" 2> /dev/null || true

  if [ "$bucket" != "None" ]; then
    log "Bucket ${bucket}"
    aws s3 rm "s3://${bucket}" --recursive > /dev/null
    aws s3api delete-bucket --bucket "$bucket"
  fi

  if [ "$vpc" != "None" ]; then
    log "Network in ${vpc}"
    local id
    for id in $(aws ec2 describe-security-groups --filters "Name=vpc-id,Values=${vpc}" \
      --query "SecurityGroups[?GroupName!='default'].GroupId" --output text); do
      aws ec2 delete-security-group --group-id "$id"
    done
    for id in $(aws ec2 describe-route-tables --filters "Name=vpc-id,Values=${vpc}" \
      --query 'RouteTables[].Associations[?!Main].RouteTableAssociationId' --output text); do
      aws ec2 disassociate-route-table --association-id "$id"
    done
    # shellcheck disable=SC2016 # backticks are a JMESPath literal, not a shell expansion
    for id in $(aws ec2 describe-route-tables --filters "Name=vpc-id,Values=${vpc}" \
      --query 'RouteTables[?length(Associations[?Main]) == `0`].RouteTableId' --output text); do
      aws ec2 delete-route-table --route-table-id "$id"
    done
    for id in $(aws ec2 describe-internet-gateways --filters "Name=attachment.vpc-id,Values=${vpc}" \
      --query 'InternetGateways[].InternetGatewayId' --output text); do
      aws ec2 detach-internet-gateway --internet-gateway-id "$id" --vpc-id "$vpc"
      aws ec2 delete-internet-gateway --internet-gateway-id "$id"
    done
    for id in $(aws ec2 describe-subnets --filters "Name=vpc-id,Values=${vpc}" \
      --query 'Subnets[].SubnetId' --output text); do
      aws ec2 delete-subnet --subnet-id "$id"
    done
    aws ec2 delete-vpc --vpc-id "$vpc"
  fi
  log "Removed."
}

case "${1:-}" in
  "") build ;;
  --destroy) destroy ;;
  *)
    log "usage: $0 [--destroy]"
    exit 2
    ;;
esac
