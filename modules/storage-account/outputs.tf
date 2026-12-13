# primary_access_key and connection strings are deliberately NOT output: they
# are secrets, outputs are stored in plain text in the state file, and access
# keys are disabled by default anyway. Grant access with the role-assignment
# module instead (e.g. Storage Blob Data Contributor, scoped to this account).

output "id" {
  description = "Resource ID of the storage account; use as the scope for role assignments."
  value       = azurerm_storage_account.this.id
}

output "name" {
  description = "Name of the storage account."
  value       = azurerm_storage_account.this.name
}

output "primary_blob_endpoint" {
  description = "Blob service URL, e.g. https://<name>.blob.core.windows.net/."
  value       = azurerm_storage_account.this.primary_blob_endpoint
}
