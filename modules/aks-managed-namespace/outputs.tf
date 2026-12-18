output "id" {
  description = "Azure resource ID of the managed namespace. Use it as the SCOPE of role assignments (e.g. AKS Namespace User, AKS RBAC Writer) to grant access to this namespace only."
  value       = azapi_resource.this.id
}

output "name" {
  description = "Kubernetes namespace name."
  value       = azapi_resource.this.name
}
