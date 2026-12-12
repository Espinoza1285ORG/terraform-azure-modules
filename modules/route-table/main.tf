locals {
  # Every resource created by these modules is marked as Terraform-managed, so
  # nobody edits it by hand in the Portal. The module's tag wins over the caller's.
  tags = merge(var.tags, { managed_by = "terraform" })
}

# Routes are deliberately NOT defined here. They live in the separate route
# module (azurerm_route); mixing inline route blocks with azurerm_route
# resources makes Terraform delete the other kind's routes on every run.
#
# Every subnet already has Azure's system routes: the VNet's own range stays
# in the VNet (VnetLocal), 0.0.0.0/0 goes to the Internet, and private ranges
# outside the VNet are dropped (None). Routes added to this table override
# system routes with the same prefix; the most specific prefix always wins.
resource "azurerm_route_table" "this" {
  name                          = var.name
  resource_group_name           = var.resource_group_name
  location                      = var.location
  bgp_route_propagation_enabled = var.bgp_route_propagation_enabled
  tags                          = local.tags
}
