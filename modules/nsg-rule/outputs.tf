output "id" {
  description = "Full Azure resource ID of the rule."
  value       = azurerm_network_security_rule.this.id
}

output "name" {
  description = "Rule name."
  value       = azurerm_network_security_rule.this.name
}
