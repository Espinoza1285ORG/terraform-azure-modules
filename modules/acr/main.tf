locals {
  # Every resource created by these modules is marked as Terraform-managed, so
  # nobody edits it by hand in the Portal. The module's tag wins over the caller's.
  tags = merge(var.tags, { managed_by = "terraform" })
}

# A private Docker image registry. Access is ONLY through Entra ID identities
# and role assignments (role-assignment module), never shared credentials:
#   - AKS kubelet identity  -> AcrPull  (download images)
#   - CI/CD pipeline (OIDC) -> AcrPush  (upload images)
#
# Premium-only settings (retention, content trust, private endpoints, zone
# redundancy, network rules) are deliberately not exposed: setting them on a
# Basic or Standard registry makes Azure reject the deployment.
resource "azurerm_container_registry" "this" {
  name                = var.name
  resource_group_name = var.resource_group_name
  location            = var.location
  sku                 = var.sku

  # (fixed) The admin user is one shared username/password with full push and
  # pull rights. Disabled so access always uses identities + RBAC.
  admin_enabled = false

  # (fixed) Nobody can download images without logging in.
  anonymous_pull_enabled = false

  # (fixed) Reachable from the internet, but every request still needs an Entra
  # ID login and a role. Disabling it requires Premium + private networking, and
  # GitHub-hosted runners must be able to reach the registry to push images.
  public_network_access_enabled = true

  tags = local.tags
}
