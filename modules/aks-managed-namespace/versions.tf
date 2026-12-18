terraform {
  # 1.9+ lets validation rules reference other variables.
  required_version = ">= 1.9"

  required_providers {
    # azurerm 4.x has no resource for AKS managed namespaces yet, so this module
    # uses azapi: Microsoft's provider that can create ANY Azure resource type by
    # sending its REST API body directly. It signs in the same way as azurerm.
    azapi = {
      source  = "Azure/azapi"
      version = "~> 2.0"
    }
  }

  # No provider block on purpose: the caller supplies login settings.
}
