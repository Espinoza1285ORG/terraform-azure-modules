# An identity has THREE different IDs. Using the wrong one is a common mistake:
#   id            -> attach the identity to a resource (e.g. AKS)
#   principal_id  -> role assignments ("give THIS principal the AcrPull role")
#   client_id     -> log in as the identity (e.g. AKS kubelet settings, apps)

output "id" {
  description = "Azure resource ID of the identity. Use it to ATTACH the identity to a resource, e.g. AKS."
  value       = azurerm_user_assigned_identity.this.id
}

output "name" {
  description = "Identity name."
  value       = azurerm_user_assigned_identity.this.name
}

output "principal_id" {
  description = "Object ID of the identity in Entra ID. Use it for ROLE ASSIGNMENTS (the role-assignment module's principal_id input)."
  value       = azurerm_user_assigned_identity.this.principal_id
}

output "client_id" {
  description = "Client (application) ID the identity LOGS IN with, e.g. AKS kubelet identity settings or workload identity."
  value       = azurerm_user_assigned_identity.this.client_id
}

output "tenant_id" {
  description = "ID of the Entra ID tenant (directory) the identity belongs to."
  value       = azurerm_user_assigned_identity.this.tenant_id
}

output "federated_credential_names" {
  description = "Names of the federated credentials created on the identity (empty if none)."
  value       = sort(keys(azurerm_federated_identity_credential.this))
}
