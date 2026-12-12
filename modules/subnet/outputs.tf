output "id" {
  description = "Full Azure resource ID of the subnet. AKS and the NSG / route table associations need this."
  value       = azurerm_subnet.this.id
}

output "name" {
  description = "Subnet name."
  value       = azurerm_subnet.this.name
}

output "address_prefixes" {
  description = "IP range(s) the subnet uses."
  value       = azurerm_subnet.this.address_prefixes
}

output "virtual_network_name" {
  description = "VNet the subnet belongs to."
  value       = azurerm_subnet.this.virtual_network_name
}
