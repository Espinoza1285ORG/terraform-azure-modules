locals {
  # Marked as Terraform-managed, like every resource from these modules.
  tags = merge(var.tags, { managed_by = "terraform" })
}

# An extra USER node pool (a group of identical VMs) in an existing AKS cluster.
#
# The cluster's default pool runs Kubernetes' own pods (DNS, metrics...). Apps
# run on a pool like this one, so a busy app can't starve the system pods, and
# each pool can have its own VM size and node count.
#
# The VMs are Regular (normal price), not Spot: Azure can take Spot VMs back at
# any time, which would take the app down.
resource "azurerm_kubernetes_cluster_node_pool" "this" {
  name                  = var.name
  kubernetes_cluster_id = var.cluster_id
  mode                  = "User"
  priority              = "Regular"

  vm_size              = var.vm_size
  vnet_subnet_id       = var.vnet_subnet_id
  orchestrator_version = var.kubernetes_version
  os_disk_size_gb      = var.os_disk_size_gb
  os_disk_type         = "Managed"
  zones                = var.zones

  # A fixed number of nodes (no autoscaler), so the cost never grows by itself.
  auto_scaling_enabled = false
  node_count           = var.node_count

  # Labels let pods ASK for this pool (nodeSelector); taints keep pods OFF it
  # unless they tolerate the taint. null when empty, so pools without them
  # (like apppool) show no change.
  node_labels = length(var.node_labels) > 0 ? var.node_labels : null
  node_taints = length(var.node_taints) > 0 ? var.node_taints : null

  # Changing settings such as vm_size rebuilds the pool through a temporary
  # pool with this name, so the app keeps running meanwhile.
  temporary_name_for_rotation = "tmp${substr(var.name, 0, 9)}"

  upgrade_settings {
    max_surge = "1" # one extra node during upgrades (counted in the quota)
  }

  tags = local.tags
}
