output "id" {
  description = "Full Azure resource ID of the route."
  value       = azurerm_route.this.id
}

output "name" {
  description = "Route name."
  value       = azurerm_route.this.name
}
