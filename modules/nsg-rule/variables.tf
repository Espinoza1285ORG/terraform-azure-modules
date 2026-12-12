# ---------------------------------------------------------------------------
# Where the rule goes
# ---------------------------------------------------------------------------

variable "name" {
  description = "Name of the rule, e.g. allow-http-inbound."
  type        = string

  validation {
    # Azure rules: 1-80 characters; starts with a letter or digit; ends with a
    # letter, digit or '_'; only letters, digits, '-', '_' and '.' in between.
    condition     = can(regex("^[a-zA-Z0-9]([a-zA-Z0-9_.-]{0,78}[a-zA-Z0-9_])?$", var.name))
    error_message = "name must be 1-80 characters of letters, digits, '-', '_' or '.', start with a letter or digit, and end with a letter, digit or '_'."
  }
}

variable "resource_group_name" {
  description = "Resource group of the NSG (the nsg module's resource_group_name output)."
  type        = string

  validation {
    condition     = length(trimspace(var.resource_group_name)) > 0
    error_message = "resource_group_name must not be empty."
  }
}

variable "network_security_group_name" {
  description = "Name of the existing NSG to add this rule to (the nsg module's name output)."
  type        = string

  validation {
    condition     = length(trimspace(var.network_security_group_name)) > 0
    error_message = "network_security_group_name must not be empty."
  }
}

# ---------------------------------------------------------------------------
# What the rule does
# ---------------------------------------------------------------------------

variable "priority" {
  description = "Rule priority, 100-4096. Lower numbers are checked first; the first matching rule decides."
  type        = number

  validation {
    # floor() rounds down, so floor(x) == x only for whole numbers (rejects 100.5).
    condition     = var.priority >= 100 && var.priority <= 4096 && floor(var.priority) == var.priority
    error_message = "priority must be a whole number from 100 to 4096."
  }
}

variable "direction" {
  description = "Inbound (traffic coming into the subnet) or Outbound (traffic leaving it)."
  type        = string

  validation {
    # Exact capitals, so Terraform never sees "inbound" vs "Inbound" as a change.
    condition     = contains(["Inbound", "Outbound"], var.direction)
    error_message = "direction must be exactly Inbound or Outbound."
  }
}

variable "access" {
  description = "Allow or Deny traffic that matches this rule."
  type        = string

  validation {
    condition     = contains(["Allow", "Deny"], var.access)
    error_message = "access must be exactly Allow or Deny."
  }
}

variable "protocol" {
  description = "Tcp, Udp, Icmp (ping), Esp, Ah (VPN protocols) or * for any."
  type        = string

  validation {
    condition     = contains(["Tcp", "Udp", "Icmp", "Esp", "Ah", "*"], var.protocol)
    error_message = "protocol must be exactly one of Tcp, Udp, Icmp, Esp, Ah or *."
  }
}

variable "description" {
  description = "Optional note on why the rule exists (max 140 characters)."
  type        = string
  default     = null

  validation {
    # The ? : form only evaluates one side, so a null description is never measured.
    condition     = var.description == null ? true : length(var.description) <= 140
    error_message = "description must be 140 characters or fewer."
  }
}

# ---------------------------------------------------------------------------
# Ports
#
# Each entry must be "*" (any port, only on its own), a port number 1-65535,
# or a range "low-high" with low <= high. The check uses ? : chains because they
# only evaluate the branch they pick, so tonumber("*") is never attempted.
# try(..., false) turns any other error into "invalid".
# ---------------------------------------------------------------------------

variable "source_port_ranges" {
  description = "Ports the traffic is sent FROM. Almost always [\"*\"], because senders pick a random port."
  type        = list(string)
  default     = ["*"]

  validation {
    condition     = length(var.source_port_ranges) > 0
    error_message = "source_port_ranges must contain at least one entry."
  }

  validation {
    condition = alltrue([for port in var.source_port_ranges : try(
      port == "*" ? true :
      can(regex("^[0-9]+$", port)) ? tonumber(port) >= 1 && tonumber(port) <= 65535 :
      can(regex("^[0-9]+-[0-9]+$", port)) ? (
        tonumber(split("-", port)[0]) >= 1 &&
        tonumber(split("-", port)[1]) <= 65535 &&
        tonumber(split("-", port)[0]) <= tonumber(split("-", port)[1])
      ) : false,
    false)])
    error_message = "Every source_port_ranges entry must be *, a port 1-65535, or a range like 8000-8080 (low <= high)."
  }

  validation {
    condition     = length(var.source_port_ranges) == 1 || !contains(var.source_port_ranges, "*")
    error_message = "* (any port) must be the only entry in source_port_ranges."
  }
}

variable "destination_port_ranges" {
  description = "Ports the traffic is sent TO, i.e. the service, e.g. [\"443\"], [\"80\", \"443\"], [\"8000-8080\"] or [\"*\"]."
  type        = list(string)

  validation {
    condition     = length(var.destination_port_ranges) > 0
    error_message = "destination_port_ranges must contain at least one entry."
  }

  validation {
    condition = alltrue([for port in var.destination_port_ranges : try(
      port == "*" ? true :
      can(regex("^[0-9]+$", port)) ? tonumber(port) >= 1 && tonumber(port) <= 65535 :
      can(regex("^[0-9]+-[0-9]+$", port)) ? (
        tonumber(split("-", port)[0]) >= 1 &&
        tonumber(split("-", port)[1]) <= 65535 &&
        tonumber(split("-", port)[0]) <= tonumber(split("-", port)[1])
      ) : false,
    false)])
    error_message = "Every destination_port_ranges entry must be *, a port 1-65535, or a range like 8000-8080 (low <= high)."
  }

  validation {
    condition     = length(var.destination_port_ranges) == 1 || !contains(var.destination_port_ranges, "*")
    error_message = "* (any port) must be the only entry in destination_port_ranges."
  }
}

# ---------------------------------------------------------------------------
# Addresses
#
# Each entry must be "*" (any address), a service tag such as Internet,
# VirtualNetwork, AzureLoadBalancer or Storage.EastUS2, an IP address, or a
# CIDR range. Azure only accepts "*" and service tags as a single value, so
# when there are two or more entries they must all be IPs or CIDR ranges.
# ---------------------------------------------------------------------------

variable "source_address_prefixes" {
  description = "Where the traffic comes FROM, e.g. [\"Internet\"], [\"VirtualNetwork\"] or [\"10.10.0.0/24\", \"10.10.1.0/24\"]."
  type        = list(string)

  validation {
    condition     = length(var.source_address_prefixes) > 0
    error_message = "source_address_prefixes must contain at least one entry."
  }

  validation {
    condition = alltrue([for address in var.source_address_prefixes :
      address == "*" ||
      can(regex("^[A-Za-z][A-Za-z0-9]*(\\.[A-Za-z0-9]+)?$", address)) ||
      can(cidrhost(address, 0)) ||
      can(cidrhost("${address}/32", 0))
    ])
    error_message = "Every source_address_prefixes entry must be *, a service tag (e.g. Internet), an IP address or a CIDR range."
  }

  validation {
    condition = length(var.source_address_prefixes) == 1 || alltrue([for address in var.source_address_prefixes :
      can(cidrhost(address, 0)) || can(cidrhost("${address}/32", 0))
    ])
    error_message = "With more than one source_address_prefixes entry, all must be IP addresses or CIDR ranges (* and service tags must be used alone)."
  }
}

variable "destination_address_prefixes" {
  description = "Where the traffic goes TO, e.g. [\"10.10.0.0/24\"] or [\"VirtualNetwork\"]."
  type        = list(string)

  validation {
    condition     = length(var.destination_address_prefixes) > 0
    error_message = "destination_address_prefixes must contain at least one entry."
  }

  validation {
    condition = alltrue([for address in var.destination_address_prefixes :
      address == "*" ||
      can(regex("^[A-Za-z][A-Za-z0-9]*(\\.[A-Za-z0-9]+)?$", address)) ||
      can(cidrhost(address, 0)) ||
      can(cidrhost("${address}/32", 0))
    ])
    error_message = "Every destination_address_prefixes entry must be *, a service tag (e.g. VirtualNetwork), an IP address or a CIDR range."
  }

  validation {
    condition = length(var.destination_address_prefixes) == 1 || alltrue([for address in var.destination_address_prefixes :
      can(cidrhost(address, 0)) || can(cidrhost("${address}/32", 0))
    ])
    error_message = "With more than one destination_address_prefixes entry, all must be IP addresses or CIDR ranges (* and service tags must be used alone)."
  }
}
