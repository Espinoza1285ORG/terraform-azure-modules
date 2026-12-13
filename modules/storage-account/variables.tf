variable "name" {
  description = "Globally unique storage account name, e.g. sttfstatedeveus2. It becomes https://<name>.blob.core.windows.net."
  type        = string

  validation {
    # The strictest Azure naming rule: 3-24 characters, lowercase letters and
    # digits only. No dashes, unlike every other resource in these modules.
    condition     = can(regex("^[a-z0-9]{3,24}$", var.name))
    error_message = "name must be 3-24 characters of lowercase letters and digits only (no dashes, no uppercase)."
  }
}

variable "resource_group_name" {
  description = "Name of the existing resource group to create the storage account in (the resource-group module's name output)."
  type        = string

  validation {
    condition     = length(trimspace(var.resource_group_name)) > 0
    error_message = "resource_group_name must not be empty."
  }
}

variable "location" {
  description = "Azure region in its short lowercase form, e.g. eastus2 (not \"East US 2\")."
  type        = string

  validation {
    condition     = can(regex("^[a-z0-9]+$", var.location))
    error_message = "location must be a short lowercase region name such as eastus2."
  }
}

variable "account_tier" {
  description = "Performance tier. Standard (HDD-backed, cheap) suits state files and most data; Premium (SSD) costs much more."
  type        = string
  default     = "Standard"

  validation {
    condition     = contains(["Standard", "Premium"], var.account_tier)
    error_message = "account_tier must be Standard or Premium."
  }
}

variable "account_replication_type" {
  description = "How many copies Azure keeps and where. ZRS = 3 copies across 3 availability zones in one region."
  type        = string
  default     = "ZRS"

  validation {
    # LRS  = 3 copies, one datacentre (cheapest)
    # ZRS  = 3 copies, three availability zones (survives a datacentre outage)
    # GRS / RAGRS / GZRS / RAGZRS = also copied to a second region (about double the cost)
    condition     = contains(["LRS", "ZRS", "GRS", "RAGRS", "GZRS", "RAGZRS"], var.account_replication_type)
    error_message = "account_replication_type must be one of LRS, ZRS, GRS, RAGRS, GZRS, RAGZRS."
  }
}

variable "shared_access_key_enabled" {
  description = "Whether access keys (master passwords to all data) work. Keep false so access goes through Entra ID + RBAC."
  type        = bool
  default     = false
}

variable "network_default_action" {
  description = "Firewall default for traffic not matched by network_ip_rules. Deny = closed unless allowed; Allow = open to any network (authentication still required)."
  type        = string
  default     = "Deny"

  validation {
    condition     = contains(["Deny", "Allow"], var.network_default_action)
    error_message = "network_default_action must be Deny or Allow."
  }
}

variable "network_ip_rules" {
  description = "Public IPv4 addresses or CIDR ranges allowed through the firewall, e.g. [\"203.0.113.10\", \"198.51.100.0/24\"]."
  type        = list(string)
  default     = []

  validation {
    # Each entry must be an IPv4 address, optionally with a /0-/30 prefix.
    # Azure rejects /31 and /32 ranges (use the plain address instead).
    # cidrhost() additionally rejects octets above 255, e.g. 300.1.1.1.
    condition = alltrue([
      for ip in var.network_ip_rules :
      can(regex("^([0-9]{1,3}\\.){3}[0-9]{1,3}(/([0-9]|[12][0-9]|30))?$", ip)) &&
      can(cidrhost(strcontains(ip, "/") ? ip : "${ip}/32", 0))
    ])
    error_message = "network_ip_rules entries must be IPv4 addresses (203.0.113.10) or CIDR ranges up to /30 (198.51.100.0/24)."
  }
}

variable "blob_soft_delete_retention_days" {
  description = "Days a deleted blob (file) can still be restored."
  type        = number
  default     = 7

  validation {
    condition     = var.blob_soft_delete_retention_days >= 1 && var.blob_soft_delete_retention_days <= 365 && floor(var.blob_soft_delete_retention_days) == var.blob_soft_delete_retention_days
    error_message = "blob_soft_delete_retention_days must be a whole number from 1 to 365."
  }
}

variable "container_soft_delete_retention_days" {
  description = "Days a deleted container (folder) can still be restored."
  type        = number
  default     = 7

  validation {
    condition     = var.container_soft_delete_retention_days >= 1 && var.container_soft_delete_retention_days <= 365 && floor(var.container_soft_delete_retention_days) == var.container_soft_delete_retention_days
    error_message = "container_soft_delete_retention_days must be a whole number from 1 to 365."
  }
}

variable "tags" {
  description = "Tags to apply to the storage account, e.g. { environment = \"dev\" }."
  type        = map(string)
  default     = {}
}
