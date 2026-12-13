variable "name" {
  description = "Name of the user-assigned managed identity, e.g. id-aks-kubelet-dev-eus2."
  type        = string

  validation {
    # Azure rules for identities differ from network resources: 3-128 characters,
    # only letters, digits, '-' and '_' (no dots), starting with a letter or digit.
    condition     = can(regex("^[a-zA-Z0-9][a-zA-Z0-9_-]{2,127}$", var.name))
    error_message = "name must be 3-128 characters of letters, digits, '-' or '_' (no dots), starting with a letter or digit."
  }
}

variable "resource_group_name" {
  description = "Name of the existing resource group to create the identity in (the resource-group module's name output)."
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
    # Requiring the short form avoids Terraform seeing "East US 2" and "eastus2"
    # as different values and planning to replace the identity.
    condition     = can(regex("^[a-z0-9]+$", var.location))
    error_message = "location must be a short lowercase region name such as eastus2."
  }
}

variable "tags" {
  description = "Tags to apply to the identity, e.g. { environment = \"dev\" }."
  type        = map(string)
  default     = {}
}
