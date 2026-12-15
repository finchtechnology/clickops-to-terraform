# Mocked tests: no AWS credentials needed, nothing is deployed. Run from 02-refactored/aws with
#   terraform init -backend=false && terraform test
# They check that the findings stay fixed in the code. The sandbox session checks the real thing.

mock_provider "aws" {
  mock_data "aws_caller_identity" {
    defaults = {
      account_id = "000000000000"
    }
  }

  mock_data "aws_iam_policy_document" {
    defaults = {
      json = "{\"Version\":\"2012-10-17\",\"Statement\":[]}"
    }
  }

  # Resources whose ARNs feed validated arguments need ARN-shaped mock values.
  mock_resource "aws_s3_bucket" {
    defaults = {
      arn = "arn:aws:s3:::finch-clickops-test"
      id  = "finch-clickops-test"
    }
  }

  mock_resource "aws_iam_role" {
    defaults = {
      arn = "arn:aws:iam::000000000000:role/clickops-test"
    }
  }

  mock_resource "aws_cloudwatch_log_group" {
    defaults = {
      arn = "arn:aws:logs:us-east-1:000000000000:log-group:/vpc/clickops/flow-logs"
    }
  }
}

# Mock providers can't import, so every resource that imports.tf imports in a sandbox session is
# overridden here. Keep this list in step with scripts/import-aws.sh.

override_resource {
  target = module.network.aws_vpc.this
}

override_resource {
  target = module.network.aws_internet_gateway.this
}

override_resource {
  target = module.network.aws_subnet.public
}

override_resource {
  target = module.network.aws_route_table.public
}

override_resource {
  target = module.network.aws_route.public_internet
}

override_resource {
  target = module.network.aws_route_table_association.public
}

override_resource {
  target = aws_security_group.app
}

override_resource {
  target = module.data_bucket.aws_s3_bucket.this
  values = {
    arn = "arn:aws:s3:::finch-clickops-test"
    id  = "finch-clickops-test"
  }
}

override_resource {
  target = module.data_bucket.aws_s3_bucket_public_access_block.this
}

override_resource {
  target = aws_iam_role.app
  values = {
    arn = "arn:aws:iam::000000000000:role/clickops-app-role"
  }
}

override_resource {
  target = aws_iam_role_policy.app_s3
}

override_resource {
  target = aws_iam_role_policy_attachment.app_ssm
}

override_resource {
  target = aws_iam_instance_profile.app
}

override_resource {
  target = aws_instance.app
}

variables {
  bucket_name        = "finch-clickops-test"
  ami_id             = "ami-0123456789abcdef0"
  availability_zones = ["us-east-1a", "us-east-1b"]
}

run "findings_stay_fixed" {
  command = apply

  assert {
    condition     = length([for rule in aws_security_group.app.ingress : rule if rule.from_port <= 22 && rule.to_port >= 22]) == 0
    error_message = "No ingress rule may cover SSH (port 22)."
  }

  assert {
    condition     = alltrue([for rule in aws_security_group.app.ingress : !contains(rule.cidr_blocks, "0.0.0.0/0")])
    error_message = "No ingress rule may be open to the internet."
  }

  assert {
    condition     = one(aws_instance.app.metadata_options).http_tokens == "required"
    error_message = "The instance must require IMDSv2."
  }

  assert {
    condition     = aws_instance.app.associate_public_ip_address == false
    error_message = "The instance must not get a public IP."
  }

  assert {
    condition = alltrue([
      for statement in jsondecode(aws_iam_role_policy.app_s3.policy).Statement :
      !contains(flatten([statement.Action]), "s3:*") && !contains(flatten([statement.Resource]), "*")
    ])
    error_message = "The app role's S3 policy must not grant s3:* or name every bucket."
  }

  assert {
    condition     = aws_iam_role_policy_attachment.app_ssm.policy_arn == "arn:aws:iam::aws:policy/AmazonSSMManagedInstanceCore"
    error_message = "The instance role keeps SSM access, which replaces SSH."
  }
}

run "keeps_console_names" {
  command = plan

  # These names were set in the console; changing any of them would replace the resource.
  assert {
    condition = alltrue([
      aws_security_group.app.name == "clickops-app",
      aws_security_group.app.description == "app server",
      aws_iam_role.app.name == "clickops-app-role",
      aws_iam_instance_profile.app.name == "clickops-app-profile",
      aws_instance.app.ami == var.ami_id,
    ])
    error_message = "Names, the security group description and the AMI must match what the console created."
  }
}

run "rejects_a_bucket_outside_the_naming_rule" {
  command = plan

  variables {
    bucket_name = "some-other-bucket"
  }

  expect_failures = [var.bucket_name]
}
