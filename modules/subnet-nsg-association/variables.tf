# Both inputs are full Azure resource IDs. Each regex checks the ID is the
# RIGHT KIND of resource, so a route table ID cannot be passed as an NSG ID:
#   [0-9a-f]{8}-...-[0-9a-f]{12}   the subscription GUID (8-4-4-4-12 hex characters)
#   [^/]+      one or more characters that are not "/" (a single name)
#   \\.        a literal dot (a bare "." in a regex means "any character")
#
# The match is case-SENSITIVE on purpose. Azure's API accepts "resourcegroups",
# but azurerm 4.x parses IDs strictly and rejects anything other than the exact
# "resourceGroups" / "Microsoft.Network" capitals, with a long parsing error.
# Matching that here gives a short, clear message at plan time instead. IDs from
# the other modules' id outputs always have the right capitals.

variable "subnet_id" {
  description = "Full resource ID of the subnet to protect (the subnet module's id output)."
  type        = string

  validation {
    condition     = can(regex("^/subscriptions/[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}/resourceGroups/[^/]+/providers/Microsoft\\.Network/virtualNetworks/[^/]+/subnets/[^/]+$", var.subnet_id))
    error_message = "subnet_id must be a full subnet resource ID with exact capitals: /subscriptions/<guid>/resourceGroups/<rg>/providers/Microsoft.Network/virtualNetworks/<vnet>/subnets/<subnet>."
  }
}

variable "network_security_group_id" {
  description = "Full resource ID of the NSG to attach (the nsg module's id output)."
  type        = string

  validation {
    condition     = can(regex("^/subscriptions/[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}/resourceGroups/[^/]+/providers/Microsoft\\.Network/networkSecurityGroups/[^/]+$", var.network_security_group_id))
    error_message = "network_security_group_id must be a full NSG resource ID with exact capitals: /subscriptions/<guid>/resourceGroups/<rg>/providers/Microsoft.Network/networkSecurityGroups/<nsg>."
  }
}
