output "id" {
  description = "Full Azure resource ID of the route table, used by the subnet-route table association module."
  value       = azurerm_route_table.this.id
}

output "name" {
  description = "Route table name, passed to the route module."
  value       = azurerm_route_table.this.name
}

output "resource_group_name" {
  description = "Resource group the route table lives in, passed to the route module."
  value       = azurerm_route_table.this.resource_group_name
}
