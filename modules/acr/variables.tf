variable "name" {
  description = "Globally unique registry name, e.g. acrappdeveus2. It becomes the login server <name>.azurecr.io."
  type        = string

  validation {
    # Azure allows 5-50 letters and digits (no dashes). Uppercase is technically
    # allowed, but the login server is always lowercase, so we require lowercase
    # to avoid "MyAcr" vs "myacr.azurecr.io" confusion.
    condition     = can(regex("^[a-z0-9]{5,50}$", var.name))
    error_message = "name must be 5-50 characters of lowercase letters and digits only (no dashes, no uppercase)."
  }
}

variable "resource_group_name" {
  description = "Name of the existing resource group to create the registry in (the resource-group module's name output)."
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

variable "sku" {
  description = "Registry tier. Basic (~$5/month, 10 GB) suits this project; Premium (~$50/month) adds private endpoints, firewall rules and retention."
  type        = string
  default     = "Basic"

  validation {
    condition     = contains(["Basic", "Standard", "Premium"], var.sku)
    error_message = "sku must be Basic, Standard or Premium."
  }
}

variable "tags" {
  description = "Tags to apply to the registry, e.g. { environment = \"dev\" }."
  type        = map(string)
  default     = {}
}
