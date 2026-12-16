# __generated__ by Terraform
# Please review these resources and move them into your main configuration files.

# __generated__ by Terraform
resource "aws_iam_role_policy_attachment" "app_ssm" {
  id         = "clickops-app-role/arn:aws:iam::aws:policy/AmazonSSMManagedInstanceCore"
  policy_arn = "arn:aws:iam::aws:policy/AmazonSSMManagedInstanceCore"
  role       = "clickops-app-role"
}

# __generated__ by Terraform
resource "aws_s3_bucket_public_access_block" "data" {
  block_public_acls       = false
  block_public_policy     = false
  bucket                  = "finch-clickops-4597b8d2"
  id                      = "finch-clickops-4597b8d2"
  ignore_public_acls      = false
  region                  = "us-east-1"
  restrict_public_buckets = false
  skip_destroy            = null
}

# __generated__ by Terraform
resource "aws_iam_role_policy" "app_s3" {
  id          = "clickops-app-role:clickops-app-s3"
  name        = "clickops-app-s3"
  name_prefix = ""
  policy = jsonencode({
    Statement = [{
      Action   = "s3:*"
      Effect   = "Allow"
      Resource = "*"
    }]
    Version = "2012-10-17"
  })
  role = "clickops-app-role"
}

# __generated__ by Terraform
resource "aws_internet_gateway" "main" {
  arn      = "arn:aws:ec2:us-east-1:000000000000:internet-gateway/igw-0666f232c7f0cd36f"
  id       = "igw-0666f232c7f0cd36f"
  owner_id = "000000000000"
  region   = "us-east-1"
  tags     = {}
  tags_all = {}
  vpc_id   = "vpc-052272234490246d2"
}

# __generated__ by Terraform
resource "aws_route_table" "public" {
  arn              = "arn:aws:ec2:us-east-1:000000000000:route-table/rtb-0b003b70289654ece"
  id               = "rtb-0b003b70289654ece"
  owner_id         = "000000000000"
  propagating_vgws = []
  region           = "us-east-1"
  route = [{
    carrier_gateway_id         = ""
    cidr_block                 = "0.0.0.0/0"
    core_network_arn           = ""
    destination_prefix_list_id = ""
    egress_only_gateway_id     = ""
    gateway_id                 = "igw-0666f232c7f0cd36f"
    ipv6_cidr_block            = ""
    local_gateway_id           = ""
    nat_gateway_id             = ""
    network_interface_id       = ""
    odb_network_arn            = ""
    transit_gateway_id         = ""
    vpc_endpoint_id            = ""
    vpc_peering_connection_id  = ""
  }]
  tags     = {}
  tags_all = {}
  vpc_id   = "vpc-052272234490246d2"
}

# __generated__ by Terraform
resource "aws_iam_instance_profile" "app" {
  arn         = "arn:aws:iam::000000000000:instance-profile/clickops-app-profile"
  create_date = "2026-12-16T19:54:30Z"
  id          = "clickops-app-profile"
  name        = "clickops-app-profile"
  name_prefix = ""
  path        = "/"
  role        = "clickops-app-role"
  tags        = {}
  tags_all    = {}
  unique_id   = "AIPARNY3GHGJAAPSYMZDD"
}

# __generated__ by Terraform
resource "aws_subnet" "public_b" {
  arn                                            = "arn:aws:ec2:us-east-1:000000000000:subnet/subnet-012f806af6b89553a"
  assign_ipv6_address_on_creation                = false
  availability_zone                              = "us-east-1b"
  availability_zone_id                           = "use1-az2"
  cidr_block                                     = "10.20.1.0/24"
  customer_owned_ipv4_pool                       = ""
  enable_dns64                                   = false
  enable_lni_at_device_index                     = 0
  enable_resource_name_dns_a_record_on_launch    = false
  enable_resource_name_dns_aaaa_record_on_launch = false
  id                                             = "subnet-012f806af6b89553a"
  ipv4_ipam_pool_id                              = null
  ipv4_netmask_length                            = null
  ipv6_cidr_block                                = ""
  ipv6_cidr_block_association_id                 = ""
  ipv6_ipam_pool_id                              = null
  ipv6_native                                    = false
  ipv6_netmask_length                            = null
  map_customer_owned_ip_on_launch                = false
  map_public_ip_on_launch                        = true
  network_firewall_connectivity_type             = ""
  outpost_arn                                    = ""
  owner_id                                       = "000000000000"
  private_dns_hostname_type_on_launch            = "ip-name"
  region                                         = "us-east-1"
  tags                                           = {}
  tags_all                                       = {}
  vpc_id                                         = "vpc-052272234490246d2"
}

# __generated__ by Terraform
resource "aws_security_group" "app" {
  arn         = "arn:aws:ec2:us-east-1:000000000000:security-group/sg-0b25e4ce1b204671d"
  description = "app server"
  egress = [{
    cidr_blocks      = ["0.0.0.0/0"]
    description      = ""
    from_port        = 0
    ipv6_cidr_blocks = []
    prefix_list_ids  = []
    protocol         = "-1"
    security_groups  = []
    self             = false
    to_port          = 0
  }]
  id = "sg-0b25e4ce1b204671d"
  ingress = [{
    cidr_blocks      = ["0.0.0.0/0"]
    description      = ""
    from_port        = 22
    ipv6_cidr_blocks = []
    prefix_list_ids  = []
    protocol         = "tcp"
    security_groups  = []
    self             = false
    to_port          = 22
    }, {
    cidr_blocks      = ["0.0.0.0/0"]
    description      = ""
    from_port        = 80
    ipv6_cidr_blocks = []
    prefix_list_ids  = []
    protocol         = "tcp"
    security_groups  = []
    self             = false
    to_port          = 80
  }]
  name                   = "clickops-app"
  name_prefix            = ""
  owner_id               = "000000000000"
  region                 = "us-east-1"
  revoke_rules_on_delete = null
  tags                   = {}
  tags_all               = {}
  vpc_id                 = "vpc-052272234490246d2"
}

# __generated__ by Terraform
resource "aws_subnet" "public_a" {
  arn                                            = "arn:aws:ec2:us-east-1:000000000000:subnet/subnet-0ae57ee3659a44a31"
  assign_ipv6_address_on_creation                = false
  availability_zone                              = "us-east-1a"
  availability_zone_id                           = "use1-az1"
  cidr_block                                     = "10.20.0.0/24"
  customer_owned_ipv4_pool                       = ""
  enable_dns64                                   = false
  enable_lni_at_device_index                     = 0
  enable_resource_name_dns_a_record_on_launch    = false
  enable_resource_name_dns_aaaa_record_on_launch = false
  id                                             = "subnet-0ae57ee3659a44a31"
  ipv4_ipam_pool_id                              = null
  ipv4_netmask_length                            = null
  ipv6_cidr_block                                = ""
  ipv6_cidr_block_association_id                 = ""
  ipv6_ipam_pool_id                              = null
  ipv6_native                                    = false
  ipv6_netmask_length                            = null
  map_customer_owned_ip_on_launch                = false
  map_public_ip_on_launch                        = true
  network_firewall_connectivity_type             = ""
  outpost_arn                                    = ""
  owner_id                                       = "000000000000"
  private_dns_hostname_type_on_launch            = "ip-name"
  region                                         = "us-east-1"
  tags                                           = {}
  tags_all                                       = {}
  vpc_id                                         = "vpc-052272234490246d2"
}

# __generated__ by Terraform
resource "aws_route_table_association" "public_a" {
  gateway_id     = ""
  id             = "rtbassoc-03ac57b4705d28de5"
  region         = "us-east-1"
  route_table_id = "rtb-0b003b70289654ece"
  subnet_id      = "subnet-0ae57ee3659a44a31"
}

# __generated__ by Terraform
resource "aws_route_table_association" "public_b" {
  gateway_id     = ""
  id             = "rtbassoc-006e6f8adc90d7615"
  region         = "us-east-1"
  route_table_id = "rtb-0b003b70289654ece"
  subnet_id      = "subnet-012f806af6b89553a"
}

# __generated__ by Terraform
resource "aws_iam_role" "app" {
  arn = "arn:aws:iam::000000000000:role/clickops-app-role"
  assume_role_policy = jsonencode({
    Statement = [{
      Action = "sts:AssumeRole"
      Effect = "Allow"
      Principal = {
        Service = "ec2.amazonaws.com"
      }
    }]
    Version = "2012-10-17"
  })
  create_date           = "2026-12-16T19:54:29Z"
  description           = ""
  force_detach_policies = false
  id                    = "clickops-app-role"
  max_session_duration  = 3600
  name                  = "clickops-app-role"
  name_prefix           = ""
  path                  = "/"
  permissions_boundary  = ""
  tags                  = {}
  tags_all              = {}
  unique_id             = "AROARNY3GHGJOYRE7I4OE"
  inline_policy {
    name = "clickops-app-s3"
    policy = jsonencode({
      Statement = [{
        Action   = "s3:*"
        Effect   = "Allow"
        Resource = "*"
      }]
      Version = "2012-10-17"
    })
  }
}

# __generated__ by Terraform
resource "aws_vpc" "main" {
  arn                                  = "arn:aws:ec2:us-east-1:000000000000:vpc/vpc-052272234490246d2"
  assign_generated_ipv6_cidr_block     = false
  cidr_block                           = "10.20.0.0/16"
  default_network_acl_id               = "acl-0277a7581626e93d1"
  default_route_table_id               = "rtb-04ee95d39a23ae622"
  default_security_group_id            = "sg-0f10aab9df969cbe3"
  dhcp_options_id                      = "dopt-06446b27b87a1ac8d"
  enable_dns_hostnames                 = false
  enable_dns_support                   = true
  enable_network_address_usage_metrics = false
  id                                   = "vpc-052272234490246d2"
  instance_tenancy                     = "default"
  ipv4_ipam_pool_id                    = null
  ipv4_netmask_length                  = null
  ipv6_association_id                  = ""
  ipv6_cidr_block                      = ""
  ipv6_cidr_block_network_border_group = ""
  ipv6_ipam_pool_id                    = ""
  ipv6_netmask_length                  = 0
  main_route_table_id                  = "rtb-04ee95d39a23ae622"
  network_firewall_association         = []
  owner_id                             = "000000000000"
  region                               = "us-east-1"
  tags                                 = {}
  tags_all                             = {}
}

# __generated__ by Terraform
resource "aws_s3_bucket" "data" {
  arn                         = "arn:aws:s3:::finch-clickops-4597b8d2"
  bucket                      = "finch-clickops-4597b8d2"
  bucket_domain_name          = "finch-clickops-4597b8d2.s3.amazonaws.com"
  bucket_namespace            = "global"
  bucket_prefix               = ""
  bucket_region               = "us-east-1"
  bucket_regional_domain_name = "finch-clickops-4597b8d2.s3.us-east-1.amazonaws.com"
  force_destroy               = false
  hosted_zone_id              = "Z3AQBSTGFYJSTF"
  id                          = "finch-clickops-4597b8d2"
  object_lock_enabled         = false
  region                      = "us-east-1"
  tags                        = {}
  tags_all                    = {}
  grant {
    id          = "b81a08a4a1e97a5441e956f4dcb6d0ad3d192564717c25923c4eb8c912593f6d"
    permissions = ["FULL_CONTROL"]
    type        = "CanonicalUser"
    uri         = ""
  }
  server_side_encryption_configuration {
    rule {
      bucket_key_enabled = false
      apply_server_side_encryption_by_default {
        kms_master_key_id = ""
        sse_algorithm     = "AES256"
      }
    }
  }
  versioning {
    enabled    = false
    mfa_delete = false
  }
}

# __generated__ by Terraform
resource "aws_instance" "app" {
  ami                                  = "ami-035f6f1bb065869cb"
  arn                                  = "arn:aws:ec2:us-east-1:000000000000:instance/i-0652971d652a53206"
  associate_public_ip_address          = false
  availability_zone                    = "us-east-1a"
  disable_api_stop                     = false
  disable_api_termination              = false
  ebs_optimized                        = false
  force_destroy                        = false
  get_password_data                    = false
  hibernation                          = false
  host_id                              = ""
  iam_instance_profile                 = "clickops-app-profile"
  id                                   = "i-0652971d652a53206"
  instance_initiated_shutdown_behavior = "stop"
  instance_lifecycle                   = ""
  instance_state                       = "running"
  instance_type                        = "t4g.nano"
  ipv6_address_count                   = 0
  ipv6_addresses                       = []
  key_name                             = ""
  monitoring                           = false
  outpost_arn                          = ""
  password_data                        = ""
  placement_group                      = ""
  placement_group_id                   = ""
  placement_partition_number           = 0
  primary_network_interface_id         = "eni-0e6c4ab2ff5d175a8"
  private_dns                          = "ip-10-20-0-86.ec2.internal"
  private_ip                           = "10.20.0.86"
  public_dns                           = ""
  public_ip                            = ""
  region                               = "us-east-1"
  secondary_private_ips                = []
  security_groups                      = []
  source_dest_check                    = true
  spot_instance_request_id             = ""
  subnet_id                            = "subnet-0ae57ee3659a44a31"
  tags                                 = {}
  tags_all                             = {}
  tenancy                              = "default"
  user_data                            = null
  user_data_replace_on_change          = null
  volume_tags                          = null
  vpc_security_group_ids               = ["sg-0b25e4ce1b204671d"]
  capacity_reservation_specification {
    capacity_reservation_preference = "open"
  }
  cpu_options {
    amd_sev_snp           = ""
    core_count            = 2
    nested_virtualization = ""
    threads_per_core      = 1
  }
  credit_specification {
    cpu_credits = "unlimited"
  }
  enclave_options {
    enabled = false
  }
  maintenance_options {
    auto_recovery = "default"
  }
  metadata_options {
    http_endpoint               = "enabled"
    http_protocol_ipv6          = "disabled"
    http_put_response_hop_limit = 2
    http_tokens                 = "optional"
    instance_metadata_tags      = "disabled"
  }
  primary_network_interface {
    delete_on_termination = true
    network_interface_id  = "eni-0e6c4ab2ff5d175a8"
  }
  private_dns_name_options {
    enable_resource_name_dns_a_record    = false
    enable_resource_name_dns_aaaa_record = false
    hostname_type                        = "ip-name"
  }
  root_block_device {
    delete_on_termination = true
    device_name           = "/dev/xvda"
    encrypted             = false
    iops                  = 3000
    kms_key_id            = ""
    tags                  = {}
    tags_all              = {}
    throughput            = 125
    volume_id             = "vol-05e20f9cdbfcb7918"
    volume_size           = 8
    volume_type           = "gp3"
  }
}
