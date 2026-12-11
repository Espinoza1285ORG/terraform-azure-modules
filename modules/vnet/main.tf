locals {
  # Every resource created by these modules is marked as Terraform-managed, so
  # nobody edits it by hand in the Portal. The module's tag wins over the caller's.
  tags = merge(var.tags, { managed_by = "terraform" })
}

# Subnets are deliberately NOT defined here. They live in the separate subnet
# module (azurerm_subnet); mixing inline subnet blocks with azurerm_subnet
# resources makes Terraform delete and recreate subnets on every run.
resource "azurerm_virtual_network" "this" {
  name                = var.name
  resource_group_name = var.resource_group_name
  location            = var.location
  address_space       = var.address_space
  dns_servers         = var.dns_servers
  tags                = local.tags
}
