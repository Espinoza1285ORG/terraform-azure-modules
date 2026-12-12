output "id" {
  description = "ID of the association. Azure gives associations no ID of their own, so azurerm uses the subnet's ID."
  value       = azurerm_subnet_route_table_association.this.id
}
