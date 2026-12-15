terraform {
  required_version = ">= 1.17"

  required_providers {
    azurerm = {
      source  = "hashicorp/azurerm"
      version = "~> 5.0"
    }
  }

  # Local state: the Azure sandbox lasts 4 hours and its GitHub identity can't be granted roles,
  # so plans and applies run on the machine that holds the sandbox credentials.
}

provider "azurerm" {
  features {}

  subscription_id = var.subscription_id

  # The sandbox identity can't register resource providers.
  resource_provider_registrations = "none"

  # Storage account keys end up off, so Terraform signs in to storage with Entra ID.
  storage_use_azuread = true
}
