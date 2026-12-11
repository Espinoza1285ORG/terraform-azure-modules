output "id" {
  description = "Full Azure resource ID of the VNet, used for peering and role assignments."
  value       = azurerm_virtual_network.this.id
}

output "name" {
  description = "VNet name, passed to the subnet module."
  value       = azurerm_virtual_network.this.name
}

output "resource_group_name" {
  description = "Resource group the VNet lives in, passed to the subnet module."
  value       = azurerm_virtual_network.this.resource_group_name
}

output "location" {
  description = "Azure region of the VNet."
  value       = azurerm_virtual_network.this.location
}

output "address_space" {
  description = "IP ranges the VNet owns; subnets must fit inside these."
  value       = azurerm_virtual_network.this.address_space
}
