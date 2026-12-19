locals {
  # Every resource created by these modules is marked as Terraform-managed, so
  # nobody edits it by hand in the Portal. The module's tag wins over the caller's.
  tags = merge(var.tags, { managed_by = "terraform" })

  # Both maintenance windows (Kubernetes patches and node OS images) share one
  # schedule. AKS requires windows of at least 4 hours.
  maintenance_window = {
    frequency   = "Weekly"
    interval    = 1
    duration    = 4
    day_of_week = var.maintenance_day
    start_time  = var.maintenance_start_time
    utc_offset  = var.maintenance_utc_offset
  }
}

# A data source READS information and creates nothing. This one returns details
# of the identity running Terraform, including its Entra ID tenant ID.
data "azurerm_client_config" "current" {}

# An AKS cluster built from the other modules' outputs. Role assignments for
# its two identities are NOT made here; create them first with the
# role-assignment module, so permissions exist before the cluster does:
#   control plane identity -> Network Contributor on the subnet
#   control plane identity -> Managed Identity Operator on the kubelet identity
#   kubelet identity       -> AcrPull on the container registry
#
# Accepted trivy findings (each ignore below applies only to this resource):
# - AZU-0041 (CRITICAL) no API server IP allow-list, and
# - AZU-0065 private cluster disabled: GitHub-hosted runners use thousands of
#   changing IPs and cannot reach a private cluster, so either would block the
#   deployment pipeline. Protection is by identity instead: local accounts are
#   disabled, every request needs an Entra ID login AND an Azure RBAC role.
#   Callers can still set api_server_authorized_ip_ranges.
# - AZU-0040 Azure Monitor logging: Container Insights needs a Log Analytics
#   workspace; added with monitoring in Section 11.
# - AZU-0067 customer-managed disk encryption key: disks are already encrypted
#   with Microsoft-managed keys; a customer-managed key needs Key Vault + a disk
#   encryption set (extra cost). Recommended for production.
#trivy:ignore:AZU-0041
#trivy:ignore:AZU-0065
#trivy:ignore:AZU-0040
#trivy:ignore:AZU-0067
resource "azurerm_kubernetes_cluster" "this" {
  name                = var.name
  resource_group_name = var.resource_group_name
  location            = var.location
  dns_prefix          = var.name
  sku_tier            = var.sku_tier
  kubernetes_version  = var.kubernetes_version

  # --- Default node pool. With only_critical_addons_enabled it runs only
  #     Kubernetes' own pods; apps then need a user pool (aks-node-pool module) ---
  default_node_pool {
    name                 = var.node_pool_name
    vm_size              = var.node_vm_size
    vnet_subnet_id       = var.vnet_subnet_id
    orchestrator_version = var.kubernetes_version
    os_disk_size_gb      = var.os_disk_size_gb
    os_disk_type         = "Managed"
    zones                = var.zones

    # A fixed number of nodes (no autoscaler), so the cost never grows by itself.
    auto_scaling_enabled = false
    node_count           = var.node_count

    # true adds the taint CriticalAddonsOnly=true:NoSchedule, which keeps app
    # pods off this pool.
    only_critical_addons_enabled = var.only_critical_addons_enabled

    # Changing settings such as vm_size rebuilds the pool through a temporary
    # pool with this name, instead of destroying the whole cluster.
    temporary_name_for_rotation = "rotationtmp"

    upgrade_settings {
      max_surge = "1" # one extra node during upgrades (counted in the quota)
    }
  }

  # --- Identities: user-assigned, so permissions can exist before the cluster ---
  identity {
    type         = "UserAssigned"
    identity_ids = [var.control_plane_identity_id]
  }

  kubelet_identity {
    user_assigned_identity_id = var.kubelet_identity_id
    client_id                 = var.kubelet_identity_client_id
    object_id                 = var.kubelet_identity_object_id
  }

  # Workload identity: lets individual pods get their own Azure identity via
  # OIDC later, if needed. Free.
  oidc_issuer_enabled       = true
  workload_identity_enabled = true

  # --- Networking: Azure CNI Overlay + Cilium ---
  network_profile {
    network_plugin      = "azure"
    network_plugin_mode = "overlay" # pods use pod_cidr, not subnet IPs
    network_data_plane  = "cilium"
    network_policy      = "cilium" # enables Kubernetes NetworkPolicy (pod firewall)
    pod_cidr            = var.pod_cidr
    service_cidr        = var.service_cidr
    dns_service_ip      = var.dns_service_ip
    outbound_type       = "loadBalancer"
    load_balancer_sku   = "standard"
  }

  # --- Security (fixed) ---
  local_account_disabled            = true # no shared admin certificate
  role_based_access_control_enabled = true

  azure_active_directory_role_based_access_control {
    # The Entra ID tenant (directory) users log in from: the same tenant as the
    # identity running Terraform (in the pipeline, the OIDC identity).
    tenant_id          = data.azurerm_client_config.current.tenant_id
    azure_rbac_enabled = true # Kubernetes permissions are Azure role assignments
  }

  dynamic "api_server_access_profile" {
    # Only added when an allow-list is given; otherwise the API server is
    # reachable from anywhere but still requires Entra ID login + a role.
    for_each = length(var.api_server_authorized_ip_ranges) > 0 ? [1] : []
    content {
      authorized_ip_ranges = var.api_server_authorized_ip_ranges
    }
  }

  azure_policy_enabled         = true # enforces rules inside the cluster
  image_cleaner_enabled        = true # removes unused (possibly vulnerable) images
  image_cleaner_interval_hours = 168  # every 7 days

  # --- Upgrades ---
  automatic_upgrade_channel = "patch"     # patches automatic; minor versions via PR
  node_os_upgrade_channel   = "NodeImage" # weekly patched node images

  maintenance_window_auto_upgrade {
    frequency   = local.maintenance_window.frequency
    interval    = local.maintenance_window.interval
    duration    = local.maintenance_window.duration
    day_of_week = local.maintenance_window.day_of_week
    start_time  = local.maintenance_window.start_time
    utc_offset  = local.maintenance_window.utc_offset
  }

  maintenance_window_node_os {
    frequency   = local.maintenance_window.frequency
    interval    = local.maintenance_window.interval
    duration    = local.maintenance_window.duration
    day_of_week = local.maintenance_window.day_of_week
    start_time  = local.maintenance_window.start_time
    utc_offset  = local.maintenance_window.utc_offset
  }

  tags = local.tags
}
