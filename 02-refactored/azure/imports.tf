# The portal-built resources, imported straight into the module-based code. The IDs are built from
# variables, so no subscription ID is ever committed. Anything the modules need that the portal never
# built (the data subnet's NSG and its association) is created instead.
#
# Unlike AWS, Azure IDs are names, so this file is the same in every session; only the variables
# change. Once applied, the imports are no-ops.

locals {
  rg_id = "/subscriptions/${var.subscription_id}/resourceGroups/${var.resource_group_name}"
  vnet  = "${local.rg_id}/providers/Microsoft.Network/virtualNetworks/clickops-vnet"
  nsg   = "${local.rg_id}/providers/Microsoft.Network/networkSecurityGroups/clickops-app-nsg"
}

import {
  to = module.network.azurerm_virtual_network.this
  id = local.vnet
}

import {
  to = module.network.azurerm_subnet.this["app"]
  id = "${local.vnet}/subnets/clickops-app"
}

import {
  to = module.network.azurerm_subnet.this["data"]
  id = "${local.vnet}/subnets/clickops-data"
}

import {
  to = module.network.azurerm_network_security_group.this["app"]
  id = local.nsg
}

import {
  to = module.network.azurerm_network_security_rule.this["app/SSH"]
  id = "${local.nsg}/securityRules/SSH"
}

import {
  to = module.network.azurerm_network_security_rule.this["app/HTTP"]
  id = "${local.nsg}/securityRules/HTTP"
}

import {
  to = module.network.azurerm_subnet_network_security_group_association.this["app"]
  id = "${local.vnet}/subnets/clickops-app"
}

import {
  to = module.data_storage.azurerm_storage_account.this
  id = "${local.rg_id}/providers/Microsoft.Storage/storageAccounts/${var.storage_account_name}"
}

import {
  to = module.data_storage.azurerm_storage_container.this["data"]
  id = "${local.rg_id}/providers/Microsoft.Storage/storageAccounts/${var.storage_account_name}/blobServices/default/containers/data"
}
