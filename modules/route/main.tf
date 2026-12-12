# Routes cannot have tags in Azure, so unlike most modules there is no tags
# input and no managed_by tag here.
#
# A route overrides Azure's system route with the same prefix, and when several
# routes match a destination the most specific prefix (largest /number) wins.
#
# Careful on AKS subnets: sending 0.0.0.0/0 to a VirtualAppliance without a
# firewall configured for AKS cuts the nodes off from the internet, so they
# cannot pull images or reach the AKS control plane.
resource "azurerm_route" "this" {
  name                   = var.name
  resource_group_name    = var.resource_group_name
  route_table_name       = var.route_table_name
  address_prefix         = var.address_prefix
  next_hop_type          = var.next_hop_type
  next_hop_in_ip_address = var.next_hop_in_ip_address
}
