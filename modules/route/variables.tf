# ---------------------------------------------------------------------------
# Where the route goes
# ---------------------------------------------------------------------------

variable "name" {
  description = "Name of the route, e.g. internet-egress or block-prod."
  type        = string

  validation {
    # Azure rules: 1-80 characters; starts with a letter or digit; ends with a
    # letter, digit or '_'; only letters, digits, '-', '_' and '.' in between.
    condition     = can(regex("^[a-zA-Z0-9]([a-zA-Z0-9_.-]{0,78}[a-zA-Z0-9_])?$", var.name))
    error_message = "name must be 1-80 characters of letters, digits, '-', '_' or '.', start with a letter or digit, and end with a letter, digit or '_'."
  }
}

variable "resource_group_name" {
  description = "Resource group of the route table (the route-table module's resource_group_name output)."
  type        = string

  validation {
    condition     = length(trimspace(var.resource_group_name)) > 0
    error_message = "resource_group_name must not be empty."
  }
}

variable "route_table_name" {
  description = "Name of the existing route table to add this route to (the route-table module's name output)."
  type        = string

  validation {
    condition     = length(trimspace(var.route_table_name)) > 0
    error_message = "route_table_name must not be empty."
  }
}

# ---------------------------------------------------------------------------
# What the route does
# ---------------------------------------------------------------------------

variable "address_prefix" {
  description = "Destination this route applies to: a CIDR range such as 0.0.0.0/0 or 10.20.0.0/16, or a service tag such as AzureCloud or Storage.EastUS2."
  type        = string

  validation {
    condition = (
      can(cidrhost(var.address_prefix, 0)) ||
      can(regex("^[A-Za-z][A-Za-z0-9]*(\\.[A-Za-z0-9]+)?$", var.address_prefix))
    )
    error_message = "address_prefix must be a CIDR range (e.g. 10.20.0.0/16) or a service tag (e.g. AzureCloud)."
  }

  validation {
    # Azure only accepts a range written from its network address: 10.10.1.0/24,
    # not 10.10.1.5/24. cidrhost(range, 0) returns the real network address, so it
    # must equal the address that was typed. Service tags skip this check.
    condition     = can(cidrhost(var.address_prefix, 0)) ? cidrhost(var.address_prefix, 0) == split("/", var.address_prefix)[0] : true
    error_message = "A CIDR address_prefix must start on its network address, e.g. 10.10.1.0/24 rather than 10.10.1.5/24."
  }
}

variable "next_hop_type" {
  description = "Where matching traffic is sent: Internet, VnetLocal, VirtualAppliance (a firewall; needs next_hop_in_ip_address), VirtualNetworkGateway (a VPN gateway) or None (dropped)."
  type        = string

  validation {
    # Exact capitals, so Terraform never sees "internet" vs "Internet" as a change.
    condition     = contains(["Internet", "VnetLocal", "VirtualAppliance", "VirtualNetworkGateway", "None"], var.next_hop_type)
    error_message = "next_hop_type must be exactly one of Internet, VnetLocal, VirtualAppliance, VirtualNetworkGateway or None."
  }
}

variable "next_hop_in_ip_address" {
  description = "Private IP of the appliance (e.g. a firewall) to send traffic to. Required when next_hop_type is VirtualAppliance, and not allowed for any other type."
  type        = string
  default     = null

  # Two rules compare this variable with next_hop_type (cross-variable validation,
  # Terraform 1.9+). Together they mean: "is it a VirtualAppliance?" must give the
  # same answer as "was an IP given?". They are split so each has a clear message.
  validation {
    condition     = var.next_hop_type != "VirtualAppliance" || var.next_hop_in_ip_address != null
    error_message = "next_hop_in_ip_address is required when next_hop_type is VirtualAppliance."
  }

  validation {
    condition     = var.next_hop_type == "VirtualAppliance" || var.next_hop_in_ip_address == null
    error_message = "next_hop_in_ip_address is only allowed when next_hop_type is VirtualAppliance."
  }

  validation {
    # Turning the IP into a one-address /32 range lets cidrhost() check it.
    condition     = var.next_hop_in_ip_address == null ? true : can(cidrhost("${var.next_hop_in_ip_address}/32", 0))
    error_message = "next_hop_in_ip_address must be a valid IPv4 address such as 10.10.2.4."
  }
}
