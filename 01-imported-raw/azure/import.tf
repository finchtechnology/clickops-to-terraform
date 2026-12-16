import {
  id = "/subscriptions/00000000-0000-0000-0000-000000000000/resourceGroups/1-1000f5ba-playground-sandbox/providers/Microsoft.Network/networkSecurityGroups/clickops-app-nsg"
  to = azurerm_network_security_group.res-1
}
import {
  id = "/subscriptions/00000000-0000-0000-0000-000000000000/resourceGroups/1-1000f5ba-playground-sandbox/providers/Microsoft.Network/networkSecurityGroups/clickops-app-nsg/securityRules/HTTP"
  to = azurerm_network_security_rule.res-1
}
import {
  id = "/subscriptions/00000000-0000-0000-0000-000000000000/resourceGroups/1-1000f5ba-playground-sandbox/providers/Microsoft.Network/networkSecurityGroups/clickops-app-nsg/securityRules/SSH"
  to = azurerm_network_security_rule.res-2
}
import {
  id = "/subscriptions/00000000-0000-0000-0000-000000000000/resourceGroups/1-1000f5ba-playground-sandbox/providers/Microsoft.Network/virtualNetworks/clickops-vnet"
  to = azurerm_virtual_network.res-1
}
import {
  id = "/subscriptions/00000000-0000-0000-0000-000000000000/resourceGroups/1-1000f5ba-playground-sandbox/providers/Microsoft.Network/virtualNetworks/clickops-vnet/subnets/clickops-app"
  to = azurerm_subnet.res-1
}
import {
  id = "/subscriptions/00000000-0000-0000-0000-000000000000/resourceGroups/1-1000f5ba-playground-sandbox/providers/Microsoft.Network/virtualNetworks/clickops-vnet/subnets/clickops-data"
  to = azurerm_subnet.res-2
}
import {
  id = "/subscriptions/00000000-0000-0000-0000-000000000000/resourceGroups/1-1000f5ba-playground-sandbox/providers/Microsoft.Storage/storageAccounts/clickopsfe0e4bff"
  to = azurerm_storage_account.res-1
}
import {
  id = "/subscriptions/00000000-0000-0000-0000-000000000000/resourceGroups/1-1000f5ba-playground-sandbox/providers/Microsoft.Storage/storageAccounts/clickopsfe0e4bff/blobServices/default/containers/data"
  to = azurerm_storage_container.res-1
}
import {
  id = "/subscriptions/00000000-0000-0000-0000-000000000000/resourceGroups/1-1000f5ba-playground-sandbox/providers/Microsoft.Network/virtualNetworks/clickops-vnet/subnets/clickops-app"
  to = azurerm_subnet_network_security_group_association.res-1
}
