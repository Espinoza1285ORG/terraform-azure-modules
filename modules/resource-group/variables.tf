variable "name" {
  description = "Name of the resource group, e.g. rg-platform-dev-eus2."
  type        = string

  validation {
    # Azure rules: 1-90 characters; letters, digits, '-', '_', '.', '(' and ')';
    # must not end with a period.
    condition     = length(var.name) <= 90 && can(regex("^[-\\w.()]*[-\\w()]$", var.name))
    error_message = "name must be 1-90 characters of letters, digits, '-', '_', '.', '(' or ')', and must not end with '.'."
  }
}

variable "location" {
  description = "Azure region in its short lowercase form, e.g. eastus2 (not \"East US 2\")."
  type        = string

  validation {
    # Requiring the short form avoids Terraform seeing "East US 2" and "eastus2"
    # as different values and planning to replace the resource group.
    condition     = can(regex("^[a-z0-9]+$", var.location))
    error_message = "location must be a short lowercase region name such as eastus2."
  }
}

variable "tags" {
  description = "Tags to apply to the resource group, e.g. { environment = \"dev\" }."
  type        = map(string)
  default     = {}
}
