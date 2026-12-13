# No admin_username / admin_password outputs: the admin user is disabled, and
# credentials in outputs would be stored in plain text in the state file.

output "id" {
  description = "Resource ID of the registry; use as the scope for AcrPull (AKS) and AcrPush (pipeline) role assignments."
  value       = azurerm_container_registry.this.id
}

output "name" {
  description = "Name of the registry, e.g. for: az acr login --name <name>."
  value       = azurerm_container_registry.this.name
}

output "login_server" {
  description = "Registry address used in image names, e.g. <name>.azurecr.io/python-demo-app:<git-sha>."
  value       = azurerm_container_registry.this.login_server
}
