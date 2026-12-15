# The portal-built environment, moved onto the module library (pinned to release tags) with the
# findings fixed. The imported resources keep their names and IDs; see imports.tf.

locals {
  tags = {
    environment = "sandbox"
    managed_by  = "Terraform"
    project     = "clickops-to-terraform"
  }

  # The rules the portal added to the app subnet, imported with their names and priorities.
  # Finding fixed: SSH from the internet is now denied, and HTTP only comes from inside the VNet.
  app_nsg_rules = [
    {
      name                    = "SSH"
      priority                = 300
      direction               = "Inbound"
      access                  = "Deny"
      protocol                = "Tcp"
      source_address_prefix   = "Internet"
      destination_port_ranges = ["22"]
    },
    {
      name                    = "HTTP"
      priority                = 320
      direction               = "Inbound"
      access                  = "Allow"
      protocol                = "Tcp"
      source_address_prefix   = "VirtualNetwork"
      destination_port_ranges = ["80"]
    },
  ]
}

# The VNet, both subnets and the app subnet's NSG as the portal built them, plus what it skipped:
# an NSG on the data subnet, and no default outbound internet access.
module "network" {
  #checkov:skip=CKV_TF_1:Pinned to a release tag of our own module library, so upgrades read as versions in review.
  source = "git::https://github.com/finchtechnology/terraform-modules-aws-azure.git//modules/azure/network?ref=azure-network-v1.0.0"

  name                = "clickops"
  resource_group_name = var.resource_group_name
  address_space       = "10.30.0.0/16"
  nsg_rules           = { app = local.app_nsg_rules }
  tags                = local.tags
}

# Finding fixed: no anonymous access, no public network access, Entra ID only (account keys off),
# blob versioning and soft delete, and the container made private.
module "data_storage" {
  #checkov:skip=CKV_TF_1:Pinned to a release tag of our own module library, so upgrades read as versions in review.
  source = "git::https://github.com/finchtechnology/terraform-modules-aws-azure.git//modules/azure/secure-storage?ref=azure-secure-storage-v1.0.0"

  storage_account_name = var.storage_account_name
  resource_group_name  = var.resource_group_name
  containers           = ["data"]
  tags                 = local.tags
}
