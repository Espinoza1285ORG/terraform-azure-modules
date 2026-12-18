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

# FEDERATED CREDENTIALS: let an outside system (e.g. a GitHub Actions job) sign
# in AS this identity without any password. The outside system gets a signed
# token from its own issuer (GitHub); Azure checks the token's issuer and
# subject against these entries and, if both match exactly, lets it in.
#
# Example subject: repo:my-org/my-repo:environment:dev means "only jobs of that
# repo running in its dev GitHub environment". Default {}: no credentials.
resource "azurerm_federated_identity_credential" "this" {
  for_each = var.federated_credentials

  name      = each.key
  parent_id = azurerm_user_assigned_identity.this.id
  issuer    = each.value.issuer
  subject   = each.value.subject
  audience  = each.value.audiences
}
