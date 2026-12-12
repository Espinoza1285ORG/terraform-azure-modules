locals {
  # Every resource created by these modules is marked as Terraform-managed, so
  # nobody edits it by hand in the Portal. The module's tag wins over the caller's.
  tags = merge(var.tags, { managed_by = "terraform" })
}

# Security rules are deliberately NOT defined here. They live in the separate
# nsg-rule module (azurerm_network_security_rule); mixing inline security_rule
# blocks with azurerm_network_security_rule resources makes Terraform delete the
# other kind's rules on every run.
#
# Azure still adds its six built-in default rules (priorities 65000-65500):
# allow traffic within the VNet and from Azure's load balancer, deny all other
# inbound traffic, and allow outbound traffic to the internet.
resource "azurerm_network_security_group" "this" {
  name                = var.name
  resource_group_name = var.resource_group_name
  location            = var.location
  tags                = local.tags
}
