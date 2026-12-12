variable "name" {
  description = "Name of the subnet, e.g. snet-aks-dev-eus2."
  type        = string

  validation {
    # Azure rules: 1-80 characters; starts with a letter or digit; ends with a
    # letter, digit or '_'; only letters, digits, '-', '_' and '.' in between.
    condition     = can(regex("^[a-zA-Z0-9]([a-zA-Z0-9_.-]{0,78}[a-zA-Z0-9_])?$", var.name))
    error_message = "name must be 1-80 characters of letters, digits, '-', '_' or '.', start with a letter or digit, and end with a letter, digit or '_'."
  }
}

variable "resource_group_name" {
  description = "Resource group of the VNet (the vnet module's resource_group_name output)."
  type        = string

  validation {
    condition     = length(trimspace(var.resource_group_name)) > 0
    error_message = "resource_group_name must not be empty."
  }
}

variable "virtual_network_name" {
  description = "Name of the existing VNet to create the subnet in (the vnet module's name output)."
  type        = string

  validation {
    condition     = length(trimspace(var.virtual_network_name)) > 0
    error_message = "virtual_network_name must not be empty."
  }
}

variable "vnet_address_space" {
  description = "The VNet's address ranges (the vnet module's address_space output). Used only to check the subnet fits inside the VNet."
  type        = list(string)

  validation {
    condition     = length(var.vnet_address_space) > 0 && alltrue([for range in var.vnet_address_space : can(cidrhost(range, 0))])
    error_message = "vnet_address_space must contain at least one valid CIDR range such as 10.10.0.0/16."
  }
}

variable "address_prefixes" {
  description = "IP range(s) for this subnet in CIDR notation, e.g. [\"10.10.0.0/24\"]. Must fit inside the VNet's address space."
  type        = list(string)

  validation {
    condition     = length(var.address_prefixes) > 0
    error_message = "address_prefixes must contain at least one CIDR range."
  }

  validation {
    # cidrhost() only works on a valid CIDR range; can() turns its error into false.
    condition     = alltrue([for prefix in var.address_prefixes : can(cidrhost(prefix, 0))])
    error_message = "Every address_prefixes entry must be a valid CIDR range such as 10.10.0.0/24."
  }

  validation {
    # Azure's smallest IPv4 subnet is /29 (8 addresses, 3 usable after Azure's 5 reserved).
    condition     = alltrue([for prefix in var.address_prefixes : try(tonumber(split("/", prefix)[1]) <= 29, false)])
    error_message = "Every address_prefixes entry must be /29 or larger (Azure's minimum subnet size)."
  }

  validation {
    # A prefix fits inside a VNet range when BOTH are true:
    #   1. its /number is equal or bigger (the subnet is the same size or smaller), and
    #   2. its start address, re-read with the VNet's /number, gives the VNet's start address.
    # Example: 10.10.1.0/24 in 10.10.0.0/16 -> 24 >= 16, and 10.10.1.0/16 -> 10.10.0.0. Fits.
    # try(..., false) turns any error from a malformed range into "does not fit".
    condition = alltrue([
      for prefix in var.address_prefixes : anytrue([
        for range in var.vnet_address_space : try(
          tonumber(split("/", prefix)[1]) >= tonumber(split("/", range)[1]) &&
          cidrhost("${cidrhost(prefix, 0)}/${split("/", range)[1]}", 0) == cidrhost(range, 0),
          false
        )
      ])
    ])
    error_message = "Every address_prefixes entry must fit inside one of the vnet_address_space ranges."
  }
}

variable "service_endpoints" {
  description = "Optional service endpoints, e.g. [\"Microsoft.Storage\"]. Lets the subnet reach those Azure services over Azure's backbone."
  type        = list(string)
  default     = []

  validation {
    condition     = alltrue([for endpoint in var.service_endpoints : can(regex("^Microsoft\\.[A-Za-z]+(\\.[A-Za-z]+)?$", endpoint))])
    error_message = "Every service_endpoints entry must look like Microsoft.Storage or Microsoft.KeyVault."
  }
}

variable "delegation" {
  description = "Optional: hand this subnet to one Azure service, e.g. { name = \"aci\", service_name = \"Microsoft.ContainerInstance/containerGroups\" }. Leave null for AKS with Azure CNI Overlay."
  type = object({
    name         = string
    service_name = string
    actions      = optional(list(string))
  })
  default = null

  validation {
    # The ? : form only evaluates one side, so a null delegation never has its fields read.
    condition     = var.delegation == null ? true : can(regex("^Microsoft\\.[A-Za-z]+/[A-Za-z]+$", var.delegation.service_name))
    error_message = "delegation.service_name must look like Microsoft.ContainerInstance/containerGroups."
  }
}
