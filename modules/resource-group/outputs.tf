output "id" {
  description = "Full Azure resource ID, used for role assignments scoped to this resource group."
  value       = azurerm_resource_group.this.id
}

output "name" {
  description = "Resource group name, passed to modules that create resources inside it."
  value       = azurerm_resource_group.this.name
}

output "location" {
  description = "Azure region of the resource group."
  value       = azurerm_resource_group.this.location
}
