locals {
  # Every resource created by these modules is marked as Terraform-managed, so
  # nobody edits it by hand in the Portal. The module's tag wins over the caller's.
  tags = merge(var.tags, { managed_by = "terraform" })
}

# A USER-ASSIGNED managed identity: an identity that exists as its own resource,
# so it can be created and given permissions (role assignments) BEFORE the
# resource that uses it, e.g. AKS. A system-assigned identity, by contrast, only
# exists once its resource exists and is deleted with it.
#
# Azure creates and rotates the identity's credentials itself: there is no
# password or secret anywhere, not in code, in GitHub or visible to anyone.
# Permissions are granted separately with the role-assignment module.
resource "azurerm_user_assigned_identity" "this" {
  name                = var.name
  resource_group_name = var.resource_group_name
  location            = var.location
  tags                = local.tags
}
