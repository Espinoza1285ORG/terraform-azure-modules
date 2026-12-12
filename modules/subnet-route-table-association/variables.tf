# Both inputs are full Azure resource IDs. Each regex checks the ID is the
# RIGHT KIND of resource, so an NSG ID cannot be passed as a route table ID:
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
  description = "Full resource ID of the subnet whose outgoing traffic the route table should control (the subnet module's id output)."
  type        = string

  validation {
    condition     = can(regex("^/subscriptions/[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}/resourceGroups/[^/]+/providers/Microsoft\\.Network/virtualNetworks/[^/]+/subnets/[^/]+$", var.subnet_id))
    error_message = "subnet_id must be a full subnet resource ID with exact capitals: /subscriptions/<guid>/resourceGroups/<rg>/providers/Microsoft.Network/virtualNetworks/<vnet>/subnets/<subnet>."
  }
}

variable "route_table_id" {
  description = "Full resource ID of the route table to attach (the route-table module's id output)."
  type        = string

  validation {
    condition     = can(regex("^/subscriptions/[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}/resourceGroups/[^/]+/providers/Microsoft\\.Network/routeTables/[^/]+$", var.route_table_id))
    error_message = "route_table_id must be a full route table resource ID with exact capitals: /subscriptions/<guid>/resourceGroups/<rg>/providers/Microsoft.Network/routeTables/<route-table>."
  }
}
