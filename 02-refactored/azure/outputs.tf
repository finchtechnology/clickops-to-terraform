output "vnet_id" {
  description = "ID of the virtual network."
  value       = module.network.vnet_id
}

output "subnet_ids" {
  description = "Subnet IDs by key (app, data)."
  value       = module.network.subnet_ids
}

output "nsg_ids" {
  description = "NSG IDs by subnet key."
  value       = module.network.nsg_ids
}

output "storage_account_name" {
  description = "Name of the storage account."
  value       = module.data_storage.storage_account_name
}

output "storage_public_network_access_enabled" {
  description = "Whether the storage account has a public endpoint (false after the fix)."
  value       = module.data_storage.public_network_access_enabled
}
