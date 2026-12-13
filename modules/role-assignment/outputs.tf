output "id" {
  description = "Resource ID of the role assignment itself."
  value       = azurerm_role_assignment.this.id
}

output "principal_id" {
  description = "Object ID of the principal that received the role."
  value       = azurerm_role_assignment.this.principal_id
}

output "role_definition_id" {
  description = "Full ID of the role that was granted (resolved by Azure from role_definition_name)."
  value       = azurerm_role_assignment.this.role_definition_id
}

output "scope" {
  description = "ID of what the access applies to."
  value       = azurerm_role_assignment.this.scope
}
