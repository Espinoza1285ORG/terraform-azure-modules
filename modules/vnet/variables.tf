variable "name" {
  description = "Name of the virtual network, e.g. vnet-platform-dev-eus2."
  type        = string

  validation {
    # Azure rules: 2-64 characters; starts with a letter or digit; ends with a
    # letter, digit or '_'; only letters, digits, '-', '_' and '.' in between.
    condition     = can(regex("^[a-zA-Z0-9][a-zA-Z0-9_.-]{0,62}[a-zA-Z0-9_]$", var.name))
    error_message = "name must be 2-64 characters of letters, digits, '-', '_' or '.', start with a letter or digit, and end with a letter, digit or '_'."
  }
}

variable "resource_group_name" {
  description = "Name of the existing resource group to create the VNet in (the resource-group module's name output)."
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
    # as different values and planning to replace the VNet.
    condition     = can(regex("^[a-z0-9]+$", var.location))
    error_message = "location must be a short lowercase region name such as eastus2."
  }
}

variable "address_space" {
  description = "Private IP ranges the VNet owns, in CIDR notation, e.g. [\"10.10.0.0/16\"]. Must not overlap other environments."
  type        = list(string)

  validation {
    condition     = length(var.address_space) > 0
    error_message = "address_space must contain at least one CIDR range."
  }

  validation {
    # cidrhost() only works on a valid CIDR range; can() turns its error into false.
    condition     = alltrue([for range in var.address_space : can(cidrhost(range, 0))])
    error_message = "Every address_space entry must be a valid CIDR range such as 10.10.0.0/16."
  }
}

variable "dns_servers" {
  description = "Custom DNS server IPs. Leave empty to use Azure's built-in DNS."
  type        = list(string)
  default     = []

  validation {
    # Turning each IP into a /32 range lets cidrhost() check it is a valid IP address.
    condition     = alltrue([for ip in var.dns_servers : can(cidrhost("${ip}/32", 0))])
    error_message = "Every dns_servers entry must be a valid IPv4 address such as 10.10.0.4."
  }
}

variable "tags" {
  description = "Tags to apply to the VNet, e.g. { environment = \"dev\" }."
  type        = map(string)
  default     = {}
}
