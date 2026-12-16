resource "azurerm_network_security_group" "res-1" {
  location            = "eastus"
  name                = "clickops-app-nsg"
  resource_group_name = "1-1000f5ba-playground-sandbox"
}
resource "azurerm_network_security_rule" "res-1" {
  access                      = "Allow"
  destination_address_prefix  = "*"
  destination_port_range      = "80"
  direction                   = "Inbound"
  name                        = "HTTP"
  network_security_group_name = "clickops-app-nsg"
  priority                    = 320
  protocol                    = "Tcp"
  resource_group_name         = "1-1000f5ba-playground-sandbox"
  source_address_prefix       = "Internet"
  source_port_range           = "*"
  depends_on = [
    azurerm_network_security_group.res-1,
  ]
}
resource "azurerm_network_security_rule" "res-2" {
  access                      = "Allow"
  destination_address_prefix  = "*"
  destination_port_range      = "22"
  direction                   = "Inbound"
  name                        = "SSH"
  network_security_group_name = "clickops-app-nsg"
  priority                    = 300
  protocol                    = "Tcp"
  resource_group_name         = "1-1000f5ba-playground-sandbox"
  source_address_prefix       = "Internet"
  source_port_range           = "*"
  depends_on = [
    azurerm_network_security_group.res-1,
  ]
}
resource "azurerm_virtual_network" "res-1" {
  address_space       = ["10.30.0.0/16"]
  location            = "eastus"
  name                = "clickops-vnet"
  resource_group_name = "1-1000f5ba-playground-sandbox"
}
resource "azurerm_subnet" "res-1" {
  address_prefixes     = ["10.30.0.0/24"]
  name                 = "clickops-app"
  resource_group_name  = "1-1000f5ba-playground-sandbox"
  virtual_network_name = "clickops-vnet"
  depends_on = [
    azurerm_virtual_network.res-1,
  ]
}
resource "azurerm_subnet" "res-2" {
  address_prefixes     = ["10.30.1.0/24"]
  name                 = "clickops-data"
  resource_group_name  = "1-1000f5ba-playground-sandbox"
  virtual_network_name = "clickops-vnet"
  depends_on = [
    azurerm_virtual_network.res-1,
  ]
}
resource "azurerm_storage_account" "res-1" {
  account_replication_type          = "LRS"
  account_tier                      = "Standard"
  allow_nested_items_to_be_public   = true
  infrastructure_encryption_enabled = true
  location                          = "eastus"
  name                              = "clickopsfe0e4bff"
  resource_group_name               = "1-1000f5ba-playground-sandbox"
}
resource "azurerm_storage_container" "res-1" {
  container_access_type = "blob"
  name                  = "data"
  storage_account_id    = azurerm_storage_account.res-1.id
}
resource "azurerm_subnet_network_security_group_association" "res-1" {
  network_security_group_id = azurerm_network_security_group.res-1.id
  subnet_id                 = azurerm_subnet.res-1.id
}
