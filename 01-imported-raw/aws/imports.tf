# Written by scripts/import-aws.sh: one import block per resource the console built. The names are
# what an engineer would pick on day one; the generated config for them is in generated.tf.

import {
  to = aws_vpc.main
  id = "vpc-052272234490246d2"
}

import {
  to = aws_internet_gateway.main
  id = "igw-0666f232c7f0cd36f"
}

import {
  to = aws_subnet.public_a
  id = "subnet-0ae57ee3659a44a31"
}

import {
  to = aws_subnet.public_b
  id = "subnet-012f806af6b89553a"
}

import {
  to = aws_route_table.public
  id = "rtb-0b003b70289654ece"
}

import {
  to = aws_route_table_association.public_a
  id = "subnet-0ae57ee3659a44a31/rtb-0b003b70289654ece"
}

import {
  to = aws_route_table_association.public_b
  id = "subnet-012f806af6b89553a/rtb-0b003b70289654ece"
}

import {
  to = aws_security_group.app
  id = "sg-0b25e4ce1b204671d"
}

import {
  to = aws_s3_bucket.data
  id = "finch-clickops-4597b8d2"
}

import {
  to = aws_s3_bucket_public_access_block.data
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
