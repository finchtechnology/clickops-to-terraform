# The console-built environment, moved onto the module library (pinned to release tags) with the
# findings fixed. Imported resources keep their IDs; see imports.tf.

locals {
  name = "clickops"

  tags = {
    environment = "sandbox"
    managed_by  = "Terraform"
    project     = "clickops-to-terraform"
  }
}

# VPC, internet gateway and the two public subnets the console built, plus what it skipped:
# private subnets, a locked-down default security group and flow logs.
module "network" {
  #checkov:skip=CKV_TF_1:Pinned to a release tag of our own module library, so upgrades read as versions in review.
  source = "git::https://github.com/finchtechnology/terraform-modules-aws-azure.git//modules/aws/network?ref=aws-network-v1.0.0"

  name               = local.name
  cidr_block         = "10.20.0.0/16"
  availability_zones = var.availability_zones
  tags               = local.tags
}

# Finding fixed: public access block back on, versioning, TLS-only policy.
module "data_bucket" {
  #checkov:skip=CKV_TF_1:Pinned to a release tag of our own module library, so upgrades read as versions in review.
  source = "git::https://github.com/finchtechnology/terraform-modules-aws-azure.git//modules/aws/secure-bucket?ref=aws-secure-bucket-v1.0.0"

  bucket_name = var.bucket_name

  # The sandbox is deleted after 4 hours; never set this in a long-lived account.
  force_destroy = true

  tags = local.tags
}

# Finding fixed: SSH from the internet is gone (the instance is reached through SSM), and HTTP is
# limited to the VPC, since the instance has no public IP. The name and description stay as the
# console set them, because changing either replaces the group.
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

resource "aws_iam_role" "app" {
  name = "clickops-app-role"

  assume_role_policy = jsonencode({
    Version = "2012-10-17"
    Statement = [{
      Effect    = "Allow"
      Principal = { Service = "ec2.amazonaws.com" }
      Action    = "sts:AssumeRole"
    }]
  })
}

resource "aws_iam_role_policy_attachment" "app_ssm" {
  role       = aws_iam_role.app.name
  policy_arn = "arn:aws:iam::aws:policy/AmazonSSMManagedInstanceCore"
}

# Finding fixed: the console granted s3:* on every bucket. The app only needs its own bucket.
resource "aws_iam_role_policy" "app_s3" {
  name = "clickops-app-s3"
  role = aws_iam_role.app.id

  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Effect   = "Allow"
        Action   = ["s3:ListBucket"]
        Resource = module.data_bucket.bucket_arn
      },
      {
        Effect   = "Allow"
        Action   = ["s3:GetObject", "s3:PutObject", "s3:DeleteObject"]
        Resource = "${module.data_bucket.bucket_arn}/*"
      },
    ]
  })
}

resource "aws_iam_instance_profile" "app" {
  name = "clickops-app-profile"
  role = aws_iam_role.app.name
}

resource "aws_instance" "app" {
  #checkov:skip=CKV_AWS_8:The console launched it with an unencrypted root volume, and encrypting one in place isn't possible: it needs a planned replacement (see docs/findings.md).
  #checkov:skip=CKV_AWS_126:Detailed monitoring adds cost a demo doesn't need.
  #checkov:skip=CKV_AWS_135:t4g instances are EBS-optimized by default; setting it explicitly would only add noise.
  ami                         = var.ami_id
  instance_type               = "t4g.nano"
  subnet_id                   = module.network.public_subnet_ids[0]
  vpc_security_group_ids      = [aws_security_group.app.id]
  iam_instance_profile        = aws_iam_instance_profile.app.name
  associate_public_ip_address = false

  # Finding fixed: IMDSv2 only. The console default allowed IMDSv1, which SSRF bugs can abuse to
  # read the instance role's credentials.
  metadata_options {
    http_endpoint = "enabled"
    http_tokens   = "required"
  }

  tags = { Name = "clickops-app" }
}
