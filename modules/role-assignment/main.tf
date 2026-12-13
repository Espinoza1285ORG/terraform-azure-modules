# Grants one role to one principal at one scope (Azure RBAC).
#
# Role assignments cannot be tagged in Azure, so there is no tags variable;
# use description to record why the access exists.
#
# name is left out on purpose: Azure needs a GUID name for each assignment, and
# azurerm generates a random one for us.
resource "azurerm_role_assignment" "this" {
  scope                = var.scope
  role_definition_name = var.role_definition_name
  principal_id         = var.principal_id
  principal_type       = var.principal_type
  description          = var.description
}
