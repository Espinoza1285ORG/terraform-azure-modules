# A role assignment answers three questions:
#   WHO?      principal_id         (e.g. the AKS kubelet identity)
#   WHAT?     role_definition_name (e.g. AcrPull)
#   WHERE?    scope                (e.g. just the ACR, not the whole subscription)
#
# Regex reminders:
#   [0-9a-f]{8}-...-[0-9a-f]{12}   a GUID (8-4-4-4-12 lowercase hex characters)
#   [^/]+      one or more characters that are not "/" (a single name)
#   \\.        a literal dot
#   ( ... )?   the group in brackets is optional

variable "scope" {
  description = "Full ID of what the access applies to: a subscription, a resource group or a single resource (e.g. the acr module's id output)."
  type        = string

  validation {
    # Allowed shapes (narrowest is best):
    #   /subscriptions/<guid>
    #   /subscriptions/<guid>/resourceGroups/<rg>
    #   /subscriptions/<guid>/resourceGroups/<rg>/providers/<Namespace.Name>/<type>/<name>[/<child-type>/<child-name>...]
    # Case-sensitive on purpose: azurerm 4.x rejects "resourcegroups" with a long
    # parsing error, so we give a short, clear one at plan time instead.
    condition     = can(regex("^/subscriptions/[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}(/resourceGroups/[^/]+(/providers/[A-Za-z0-9]+\\.[A-Za-z0-9]+(/[^/]+/[^/]+)+)?)?$", var.scope))
    error_message = "scope must be a full ID with exact capitals: /subscriptions/<guid>, optionally followed by /resourceGroups/<rg> and /providers/<Namespace.Name>/<type>/<name>."
  }
}

variable "role_definition_name" {
  description = "Name of the built-in or custom role to grant, e.g. AcrPull or Network Contributor."
  type        = string

  validation {
    condition     = length(trimspace(var.role_definition_name)) > 0
    error_message = "role_definition_name must not be empty."
  }

  validation {
    # Least-privilege guard. Both roles can grant access to others (including
    # themselves), so a mistake or a compromised pipeline could escalate to full
    # control. Nothing in this project needs them via Terraform. lower() makes
    # the check case-insensitive, like Azure's own role name lookup.
    condition     = !contains(["owner", "user access administrator"], lower(trimspace(var.role_definition_name)))
    error_message = "role_definition_name must not be Owner or User Access Administrator: they can grant access to others (privilege escalation). Use the narrowest role that works, e.g. AcrPull."
  }
}

variable "principal_id" {
  description = "Object (principal) ID of who gets the access, e.g. the managed-identity module's principal_id output (NOT client_id)."
  type        = string

  validation {
    condition     = can(regex("^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$", var.principal_id))
    error_message = "principal_id must be a lowercase GUID such as 00000000-0000-0000-0000-000000000000 (use the identity's principal_id output, not its name or resource ID)."
  }
}

variable "principal_type" {
  description = "Kind of principal. Managed identities are ServicePrincipal. Setting it lets Azure skip a directory lookup that can fail for brand-new identities."
  type        = string
  default     = "ServicePrincipal"

  validation {
    condition     = contains(["ServicePrincipal", "User", "Group"], var.principal_type)
    error_message = "principal_type must be ServicePrincipal, User or Group (managed identities are ServicePrincipal)."
  }
}

variable "description" {
  description = "Optional note explaining why this access exists, shown in the Azure portal."
  type        = string
  default     = null
}
