output "id" {
  description = "Full Azure resource ID of the NSG, used by the subnet-NSG association module."
  value       = azurerm_network_security_group.this.id
}

output "name" {
  description = "NSG name, passed to the nsg-rule module."
  value       = azurerm_network_security_group.this.name
}

output "resource_group_name" {
  description = "Resource group the NSG lives in, passed to the nsg-rule module."
  value       = azurerm_network_security_group.this.resource_group_name
}

output "location" {
  description = "Azure region of the NSG."
  value       = azurerm_network_security_group.this.location
}
