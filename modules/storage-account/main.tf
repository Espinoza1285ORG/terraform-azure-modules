locals {
  # Every resource created by these modules is marked as Terraform-managed, so
  # nobody edits it by hand in the Portal. The module's tag wins over the caller's.
  tags = merge(var.tags, { managed_by = "terraform" })
}

# A storage account, secure by default. Settings marked (fixed) cannot be
# loosened by callers; the others are variables with safe defaults.
#
# IMPORTANT for callers: with shared_access_key_enabled = false (the default),
# the azurerm provider must be configured with storage_use_azuread = true, so
# it talks to storage with Entra ID instead of access keys. Terragrunt sets this.
#
# Accepted trivy findings (each ignore below applies only to this resource):
# - AZU-0058 geo-redundant replication: ZRS (3 zones, one region) is a deliberate
#   cost choice; GRS roughly doubles the cost. Callers can still pick GRS/GZRS.
# - AZU-0057 logging: trivy checks legacy "classic" Storage Analytics logging.
#   Logging will use Azure Monitor diagnostic settings to a Log Analytics
#   workspace instead, added with monitoring in Section 11.
#trivy:ignore:AZU-0058
#trivy:ignore:AZU-0057
resource "azurerm_storage_account" "this" {
  name                     = var.name
  resource_group_name      = var.resource_group_name
  location                 = var.location
  account_kind             = "StorageV2" # (fixed) the current general-purpose kind
  account_tier             = var.account_tier
  account_replication_type = var.account_replication_type

  # --- Encryption in transit (fixed) ---
  https_traffic_only_enabled = true     # no plain HTTP
  min_tls_version            = "TLS1_2" # older TLS versions have known weaknesses

  # --- Encryption at rest (fixed) ---
  # Azure always encrypts stored data; this adds a second, independent layer
  # (double encryption). Free, but can ONLY be set when the account is created.
  infrastructure_encryption_enabled = true

  # --- Who can get in ---
  allow_nested_items_to_be_public  = false # (fixed) no container can ever be made public
  shared_access_key_enabled        = var.shared_access_key_enabled
  default_to_oauth_authentication  = true  # (fixed) the Portal uses Entra ID, not keys
  cross_tenant_replication_enabled = false # (fixed) data cannot be copied to other tenants

  # --- Firewall ---
  network_rules {
    default_action = var.network_default_action
    ip_rules       = var.network_ip_rules
    # Lets trusted Azure services (e.g. Azure Backup, Monitor) through the firewall.
    bypass = ["AzureServices"]
  }

  # --- Recovery: protects state files from accidental overwrite or deletion ---
  blob_properties {
    versioning_enabled = true # (fixed) every overwrite keeps the previous version

    delete_retention_policy {
      days = var.blob_soft_delete_retention_days
    }

    container_delete_retention_policy {
      days = var.container_soft_delete_retention_days
    }
  }

  tags = local.tags
}
