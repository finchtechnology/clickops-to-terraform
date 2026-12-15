# Mocked tests: no Azure credentials needed, nothing is deployed. Run from 02-refactored/azure with
#   terraform init && terraform test
# They check that the findings stay fixed in the code. The sandbox session checks the real thing.

mock_provider "azurerm" {
  # Resources the modules create (the data subnet's NSG and association) need ID-shaped values.
  mock_resource "azurerm_network_security_group" {
    defaults = {
      id = "/subscriptions/00000000-0000-0000-0000-000000000000/resourceGroups/rg-test/providers/Microsoft.Network/networkSecurityGroups/clickops-data-nsg"
    }
  }

  mock_data "azurerm_resource_group" {
    defaults = {
      location = "eastus"
    }
  }

  mock_resource "azurerm_storage_account" {
    defaults = {
      id = "/subscriptions/00000000-0000-0000-0000-000000000000/resourceGroups/rg-test/providers/Microsoft.Storage/storageAccounts/clickopstest"
    }
  }
}

# Mock providers can't import, so every resource that imports.tf imports is overridden here. Keep
# this list in step with imports.tf.

override_resource {
  target = module.network.azurerm_virtual_network.this
  values = {
    id = "/subscriptions/00000000-0000-0000-0000-000000000000/resourceGroups/rg-test/providers/Microsoft.Network/virtualNetworks/clickops-vnet"
  }
}

override_resource {
  target = module.network.azurerm_subnet.this
  values = {
    id = "/subscriptions/00000000-0000-0000-0000-000000000000/resourceGroups/rg-test/providers/Microsoft.Network/virtualNetworks/clickops-vnet/subnets/clickops-app"
  }
}

override_resource {
  target = module.network.azurerm_network_security_group.this
  values = {
    id = "/subscriptions/00000000-0000-0000-0000-000000000000/resourceGroups/rg-test/providers/Microsoft.Network/networkSecurityGroups/clickops-app-nsg"
  }
}

override_resource {
  target = module.network.azurerm_network_security_rule.this
}

override_resource {
  target = module.network.azurerm_subnet_network_security_group_association.this
}

override_resource {
  target = module.data_storage.azurerm_storage_account.this
  values = {
    id = "/subscriptions/00000000-0000-0000-0000-000000000000/resourceGroups/rg-test/providers/Microsoft.Storage/storageAccounts/clickopstest"
  }
}

override_resource {
  target = module.data_storage.azurerm_storage_container.this
}

variables {
  subscription_id      = "00000000-0000-0000-0000-000000000000"
  resource_group_name  = "rg-test"
  storage_account_name = "clickopstest"
}

run "findings_stay_fixed" {
  command = apply

  assert {
    condition = alltrue([
      for rule in local.app_nsg_rules :
      !(rule.direction == "Inbound" && rule.access == "Allow" && contains(["*", "0.0.0.0/0", "Internet", "Any"], rule.source_address_prefix))
    ])
    error_message = "No inbound rule may allow traffic from the internet."
  }

  assert {
    condition     = one([for rule in local.app_nsg_rules : rule.access if rule.name == "SSH"]) == "Deny"
    error_message = "The imported SSH rule must deny."
  }

  assert {
    condition     = output.storage_public_network_access_enabled == false
    error_message = "The storage account must have no public endpoint."
  }

  assert {
    condition     = toset(keys(output.nsg_ids)) == toset(["app", "data"])
    error_message = "Both subnets need an NSG; the portal left the data subnet without one."
  }
}

run "keeps_portal_names" {
  command = plan

  # The portal set these names; changing any of them would replace the resource.
  assert {
    condition     = toset([for rule in local.app_nsg_rules : rule.name]) == toset(["SSH", "HTTP"])
    error_message = "The imported rule names must stay SSH and HTTP."
  }
}

run "rejects_an_account_outside_the_naming_rule" {
  command = plan

  variables {
    storage_account_name = "someotheraccount"
  }

  expect_failures = [var.storage_account_name]
}
