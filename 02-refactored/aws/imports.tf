# Written by scripts/import-aws.sh for one sandbox session: the console-built resources, imported
# straight into the module-based code. Anything the modules need that the console never built
# (private subnets, flow logs, bucket versioning and policy) is created instead.

import {
  to = module.network.aws_vpc.this
  id = "vpc-052272234490246d2"
}

import {
  to = module.network.aws_internet_gateway.this
  id = "igw-0666f232c7f0cd36f"
}

import {
  to = module.network.aws_subnet.public["us-east-1a"]
  id = "subnet-0ae57ee3659a44a31"
}

import {
  to = module.network.aws_subnet.public["us-east-1b"]
  id = "subnet-012f806af6b89553a"
}

import {
  to = module.network.aws_route_table.public
  id = "rtb-0b003b70289654ece"
}

import {
  to = module.network.aws_route.public_internet
  id = "rtb-0b003b70289654ece_0.0.0.0/0"
}

import {
  to = module.network.aws_route_table_association.public["us-east-1a"]
  id = "subnet-0ae57ee3659a44a31/rtb-0b003b70289654ece"
}

import {
  to = module.network.aws_route_table_association.public["us-east-1b"]
  id = "subnet-012f806af6b89553a/rtb-0b003b70289654ece"
}

import {
  to = aws_security_group.app
  id = "sg-0b25e4ce1b204671d"
}

import {
  to = module.data_bucket.aws_s3_bucket.this
  id = "finch-clickops-4597b8d2"
}

import {
  to = module.data_bucket.aws_s3_bucket_public_access_block.this
  id = "finch-clickops-4597b8d2"
}

import {
  to = aws_iam_role.app
  id = "clickops-app-role"
}

import {
  to = aws_iam_role_policy.app_s3
  id = "clickops-app-role:clickops-app-s3"
}

import {
  to = aws_iam_role_policy_attachment.app_ssm
  id = "clickops-app-role/arn:aws:iam::aws:policy/AmazonSSMManagedInstanceCore"
}

import {
  to = aws_iam_instance_profile.app
  id = "clickops-app-profile"
}

import {
  to = aws_instance.app
  id = "i-0652971d652a53206"
}
