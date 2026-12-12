# Attaches an NSG to a subnet, so the NSG's rules check every packet entering or
# leaving the subnet. The link is its own resource so the subnet and the NSG can
# be created and changed independently. Terraform creates both before this link,
# and removes this link first on destroy (Azure won't delete an attached NSG).
#
# Azure allows at most ONE NSG per subnet (one NSG may protect many subnets).
#
# On AKS subnets, AKS also attaches its own NSG to the nodes' network cards, so
# traffic to a node passes this subnet NSG AND the AKS NSG: both must allow it.
#
# Associations have no name, location or tags.
resource "azurerm_subnet_network_security_group_association" "this" {
  subnet_id                 = var.subnet_id
  network_security_group_id = var.network_security_group_id
}
