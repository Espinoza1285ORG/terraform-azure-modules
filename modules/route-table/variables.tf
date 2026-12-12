variable "name" {
  description = "Name of the route table, e.g. rt-aks-dev-eus2."
  type        = string

  validation {
    # Azure rules: 1-80 characters; starts with a letter or digit; ends with a
    # letter, digit or '_'; only letters, digits, '-', '_' and '.' in between.
    condition     = can(regex("^[a-zA-Z0-9]([a-zA-Z0-9_.-]{0,78}[a-zA-Z0-9_])?$", var.name))
    error_message = "name must be 1-80 characters of letters, digits, '-', '_' or '.', start with a letter or digit, and end with a letter, digit or '_'."
  }
}

variable "resource_group_name" {
  description = "Name of the existing resource group to create the route table in (the resource-group module's name output)."
  type        = string

  validation {
    condition     = length(trimspace(var.resource_group_name)) > 0
    error_message = "resource_group_name must not be empty."
  }
}

variable "location" {
  description = "Azure region in its short lowercase form, e.g. eastus2. Must match the region of the subnet the route table will be attached to."
  type        = string

  validation {
    # Requiring the short form avoids Terraform seeing "East US 2" and "eastus2"
    # as different values and planning to replace the route table.
    condition     = can(regex("^[a-z0-9]+$", var.location))
    error_message = "location must be a short lowercase region name such as eastus2."
  }
}

variable "bgp_route_propagation_enabled" {
  description = "Accept routes learned over BGP from a VPN / ExpressRoute gateway. Set false when all traffic must go through a firewall. No effect without a gateway."
  type        = bool
  default     = true
}

variable "tags" {
  description = "Tags to apply to the route table, e.g. { environment = \"dev\" }."
  type        = map(string)
  default     = {}
}
