# Attaches a route table to a subnet, so its routes (plus Azure's system routes,
# most specific prefix winning) decide where traffic LEAVING the subnet goes.
# Routes do not affect traffic coming into the subnet.
#
# The link is its own resource so the subnet and the route table can be created
# and changed independently. Terraform creates both before this link, and
# removes this link first on destroy.
#
# Azure allows at most ONE route table per subnet (one table may serve many subnets).
#
# AKS: with Azure CNI Overlay (the mode these modules assume) AKS needs no routes
# of its own, so this table is fully yours. The older kubenet mode manages a
# route table itself; attaching your own table there needs extra care.
#
# Associations have no name, location or tags.
resource "azurerm_subnet_route_table_association" "this" {
  subnet_id      = var.subnet_id
  route_table_id = var.route_table_id
}
