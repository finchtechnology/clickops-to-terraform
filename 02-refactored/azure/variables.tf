# The subscription ID is an input, never committed: export TF_VAR_subscription_id before planning.
# The other two differ in every sandbox; scripts/import-azure.sh writes them to session.auto.tfvars.

variable "subscription_id" {
  description = "Subscription to manage (from az account show). Builds the import IDs; never commit it."
  type        = string
  # Not marked sensitive: Terraform refuses a sensitive value in an import ID. It is still never
  # committed, and the redact script removes it from anything posted.
}

variable "resource_group_name" {
  description = "The existing resource group the portal-built resources are in. Nothing here creates one."
  type        = string
}

variable "storage_account_name" {
  description = "Name of the storage account the portal created (clickops<random>)."
  type        = string

  validation {
    condition     = can(regex("^clickops[a-z0-9]{1,16}$", var.storage_account_name))
    error_message = "storage_account_name must be clickops followed by lowercase letters or digits."
  }
}
