# Tests for the aks module. Run from modules/aks with: terraform test
#
# mock_provider replaces the real azurerm provider with a fake one, so these
# tests never contact Azure, need no login and cost nothing. The GUIDs and IDs
# below are made-up placeholders, not real subscriptions or identities.
#
# The mock invents random strings for data sources, but azurerm still checks
# that tenant_id is a UUID, so mock_data gives the client config a fake one.
mock_provider "azurerm" {
  mock_data "azurerm_client_config" {
    defaults = {
      tenant_id = "33333333-3333-3333-3333-333333333333"
    }
  }
}

# Valid defaults shared by every run below; each run overrides only what it tests.
variables {
  name                       = "aks-test-dev-eus2"
  resource_group_name        = "rg-test-dev-eus2"
  location                   = "eastus2"
  vnet_subnet_id             = "/subscriptions/00000000-0000-0000-0000-000000000000/resourceGroups/rg-test-dev-eus2/providers/Microsoft.Network/virtualNetworks/vnet-test-dev-eus2/subnets/snet-aks"
  control_plane_identity_id  = "/subscriptions/00000000-0000-0000-0000-000000000000/resourceGroups/rg-test-dev-eus2/providers/Microsoft.ManagedIdentity/userAssignedIdentities/id-aks-cp-dev-eus2"
  kubelet_identity_id        = "/subscriptions/00000000-0000-0000-0000-000000000000/resourceGroups/rg-test-dev-eus2/providers/Microsoft.ManagedIdentity/userAssignedIdentities/id-aks-kubelet-dev-eus2"
  kubelet_identity_client_id = "11111111-1111-1111-1111-111111111111"
  kubelet_identity_object_id = "22222222-2222-2222-2222-222222222222"
}

# ===========================================================================
# Happy path: one test per design area, checking every default
# ===========================================================================

run "basics_are_passed_through" {
  command = plan

  assert {
    condition     = azurerm_kubernetes_cluster.this.name == "aks-test-dev-eus2"
    error_message = "Cluster name was not passed through."
  }

  assert {
    condition     = azurerm_kubernetes_cluster.this.dns_prefix == "aks-test-dev-eus2"
    error_message = "dns_prefix should equal the cluster name."
  }

  assert {
    condition     = azurerm_kubernetes_cluster.this.resource_group_name == "rg-test-dev-eus2"
    error_message = "Resource group name was not passed through."
  }

  assert {
    condition     = azurerm_kubernetes_cluster.this.location == "eastus2"
    error_message = "Location was not passed through."
  }

  assert {
    condition     = azurerm_kubernetes_cluster.this.sku_tier == "Free"
    error_message = "sku_tier should default to Free."
  }

  assert {
    condition     = azurerm_kubernetes_cluster.this.tags["managed_by"] == "terraform"
    error_message = "managed_by tag was not added."
  }
}

run "networking_defaults_are_applied" {
  command = plan

  assert {
    condition     = azurerm_kubernetes_cluster.this.network_profile[0].network_plugin == "azure"
    error_message = "network_plugin must be azure."
  }

  assert {
    condition     = azurerm_kubernetes_cluster.this.network_profile[0].network_plugin_mode == "overlay"
    error_message = "network_plugin_mode must be overlay."
  }

  assert {
    condition     = azurerm_kubernetes_cluster.this.network_profile[0].network_policy == "cilium"
    error_message = "network_policy must be cilium."
  }

  assert {
    condition     = azurerm_kubernetes_cluster.this.network_profile[0].network_data_plane == "cilium"
    error_message = "network_data_plane must be cilium."
  }

  assert {
    condition     = azurerm_kubernetes_cluster.this.network_profile[0].pod_cidr == "192.168.0.0/16"
    error_message = "pod_cidr default is wrong."
  }

  assert {
    condition     = azurerm_kubernetes_cluster.this.network_profile[0].service_cidr == "172.16.0.0/16"
    error_message = "service_cidr default is wrong."
  }

  assert {
    condition     = azurerm_kubernetes_cluster.this.network_profile[0].dns_service_ip == "172.16.0.10"
    error_message = "dns_service_ip default is wrong."
  }

  assert {
    condition     = azurerm_kubernetes_cluster.this.network_profile[0].outbound_type == "loadBalancer"
    error_message = "outbound_type must be loadBalancer."
  }
}

run "identities_are_wired" {
  command = plan

  assert {
    condition     = azurerm_kubernetes_cluster.this.identity[0].type == "UserAssigned"
    error_message = "Cluster identity must be UserAssigned."
  }

  assert {
    condition     = contains(azurerm_kubernetes_cluster.this.identity[0].identity_ids, var.control_plane_identity_id)
    error_message = "Control plane identity was not attached."
  }

  assert {
    condition     = azurerm_kubernetes_cluster.this.kubelet_identity[0].user_assigned_identity_id == var.kubelet_identity_id
    error_message = "Kubelet identity ID was not passed through."
  }

  assert {
    condition     = azurerm_kubernetes_cluster.this.kubelet_identity[0].client_id == "11111111-1111-1111-1111-111111111111"
    error_message = "Kubelet client ID was not passed through."
  }

  assert {
    condition     = azurerm_kubernetes_cluster.this.kubelet_identity[0].object_id == "22222222-2222-2222-2222-222222222222"
    error_message = "Kubelet object ID was not passed through."
  }

  assert {
    condition     = azurerm_kubernetes_cluster.this.oidc_issuer_enabled && azurerm_kubernetes_cluster.this.workload_identity_enabled
    error_message = "OIDC issuer and workload identity must be enabled."
  }
}

run "security_defaults_are_applied" {
  command = plan

  assert {
    condition     = azurerm_kubernetes_cluster.this.local_account_disabled == true
    error_message = "Local accounts must be disabled (Entra ID login only)."
  }

  assert {
    condition     = azurerm_kubernetes_cluster.this.role_based_access_control_enabled == true
    error_message = "Kubernetes RBAC must be enabled."
  }

  assert {
    condition     = azurerm_kubernetes_cluster.this.azure_active_directory_role_based_access_control[0].azure_rbac_enabled == true
    error_message = "Azure RBAC for Kubernetes must be enabled."
  }

  assert {
    condition     = azurerm_kubernetes_cluster.this.azure_active_directory_role_based_access_control[0].tenant_id == "33333333-3333-3333-3333-333333333333"
    error_message = "Entra ID tenant must come from the identity running Terraform."
  }

  assert {
    condition     = azurerm_kubernetes_cluster.this.azure_policy_enabled == true
    error_message = "Azure Policy add-on must be enabled."
  }

  assert {
    condition     = azurerm_kubernetes_cluster.this.image_cleaner_enabled == true && azurerm_kubernetes_cluster.this.image_cleaner_interval_hours == 168
    error_message = "Image cleaner must be enabled every 168 hours."
  }
}

run "node_pool_defaults_are_applied" {
  command = plan

  assert {
    condition     = azurerm_kubernetes_cluster.this.default_node_pool[0].name == "system"
    error_message = "Node pool name should default to system."
  }

  assert {
    condition     = azurerm_kubernetes_cluster.this.default_node_pool[0].vm_size == "Standard_B2s"
    error_message = "VM size should default to Standard_B2s."
  }

  assert {
    condition     = azurerm_kubernetes_cluster.this.default_node_pool[0].vnet_subnet_id == var.vnet_subnet_id
    error_message = "Subnet ID was not passed through."
  }

  assert {
    condition     = azurerm_kubernetes_cluster.this.default_node_pool[0].os_disk_size_gb == 64
    error_message = "OS disk should default to 64 GB."
  }

  assert {
    condition     = azurerm_kubernetes_cluster.this.default_node_pool[0].auto_scaling_enabled == false && azurerm_kubernetes_cluster.this.default_node_pool[0].node_count == 1
    error_message = "The pool should have 1 fixed node and no autoscaler."
  }

  assert {
    condition     = azurerm_kubernetes_cluster.this.default_node_pool[0].os_disk_type == "Managed"
    error_message = "OS disk must be Managed."
  }

  assert {
    condition     = azurerm_kubernetes_cluster.this.default_node_pool[0].only_critical_addons_enabled == false
    error_message = "By default the pool should accept app pods."
  }

  assert {
    condition     = azurerm_kubernetes_cluster.this.default_node_pool[0].upgrade_settings[0].max_surge == "1"
    error_message = "max_surge must be 1."
  }
}

run "upgrade_defaults_are_applied" {
  command = plan

  assert {
    condition     = azurerm_kubernetes_cluster.this.automatic_upgrade_channel == "patch"
    error_message = "automatic_upgrade_channel must be patch."
  }

  assert {
    condition     = azurerm_kubernetes_cluster.this.node_os_upgrade_channel == "NodeImage"
    error_message = "node_os_upgrade_channel must be NodeImage."
  }

  assert {
    condition     = azurerm_kubernetes_cluster.this.maintenance_window_auto_upgrade[0].day_of_week == "Sunday" && azurerm_kubernetes_cluster.this.maintenance_window_auto_upgrade[0].start_time == "03:00"
    error_message = "Kubernetes maintenance window should default to Sunday 03:00."
  }

  assert {
    condition     = azurerm_kubernetes_cluster.this.maintenance_window_node_os[0].utc_offset == "-08:00" && azurerm_kubernetes_cluster.this.maintenance_window_node_os[0].duration == 4
    error_message = "Node OS maintenance window should default to 4 hours at UTC-08:00."
  }
}

run "caller_tags_kept_but_managed_by_cannot_be_overridden" {
  command = plan

  variables {
    tags = { environment = "dev", managed_by = "portal" }
  }

  assert {
    condition     = azurerm_kubernetes_cluster.this.tags["environment"] == "dev"
    error_message = "Caller tag was lost."
  }

  assert {
    condition     = azurerm_kubernetes_cluster.this.tags["managed_by"] == "terraform"
    error_message = "managed_by must always be terraform."
  }
}

# ===========================================================================
# 1. Basics
# ===========================================================================

run "accepts_54_character_name" {
  command = plan

  variables {
    name = "aks000000000000000000000000000000000000000000000000000"
  }
}

run "rejects_55_character_name" {
  command = plan

  variables {
    name = "aks0000000000000000000000000000000000000000000000000000"
  }

  expect_failures = [var.name]
}

run "rejects_name_with_uppercase" {
  command = plan

  variables {
    name = "AKS-test-dev"
  }

  expect_failures = [var.name]
}

run "rejects_name_ending_with_dash" {
  command = plan

  variables {
    name = "aks-test-"
  }

  expect_failures = [var.name]
}

run "rejects_name_with_underscore" {
  command = plan

  variables {
    name = "aks_test_dev"
  }

  expect_failures = [var.name]
}

run "rejects_blank_resource_group" {
  command = plan

  variables {
    resource_group_name = " "
  }

  expect_failures = [var.resource_group_name]
}

run "rejects_display_name_location" {
  command = plan

  variables {
    location = "East US 2"
  }

  expect_failures = [var.location]
}

run "accepts_standard_sku_tier" {
  command = plan

  variables {
    sku_tier = "Standard"
  }
}

run "rejects_unknown_sku_tier" {
  command = plan

  variables {
    sku_tier = "Basic"
  }

  expect_failures = [var.sku_tier]
}

# ===========================================================================
# 2. Networking
# ===========================================================================

run "rejects_vnet_id_as_subnet_id" {
  command = plan

  variables {
    vnet_subnet_id = "/subscriptions/00000000-0000-0000-0000-000000000000/resourceGroups/rg-test-dev-eus2/providers/Microsoft.Network/virtualNetworks/vnet-test-dev-eus2"
  }

  expect_failures = [var.vnet_subnet_id]
}

run "rejects_lowercase_resource_groups_in_subnet_id" {
  command = plan

  variables {
    vnet_subnet_id = "/subscriptions/00000000-0000-0000-0000-000000000000/resourcegroups/rg-test-dev-eus2/providers/Microsoft.Network/virtualNetworks/vnet-test-dev-eus2/subnets/snet-aks"
  }

  expect_failures = [var.vnet_subnet_id]
}

run "accepts_custom_non_overlapping_ranges" {
  command = plan

  variables {
    pod_cidr       = "10.244.0.0/16"
    service_cidr   = "10.96.0.0/16"
    dns_service_ip = "10.96.0.10"
  }

  assert {
    condition     = azurerm_kubernetes_cluster.this.network_profile[0].service_cidr == "10.96.0.0/16"
    error_message = "service_cidr was not passed through."
  }
}

run "rejects_pod_cidr_without_prefix" {
  command = plan

  variables {
    pod_cidr = "192.168.0.0"
  }

  expect_failures = [var.pod_cidr]
}

run "rejects_service_cidr_inside_pod_cidr" {
  command = plan

  # 192.168.128.0/17 is the upper half of 192.168.0.0/16: an overlap.
  # dns_service_ip is moved inside the new range so only the overlap fails.
  variables {
    service_cidr   = "192.168.128.0/17"
    dns_service_ip = "192.168.128.10"
  }

  expect_failures = [var.service_cidr]
}

run "rejects_pod_cidr_inside_service_cidr" {
  command = plan

  # The same overlap the other way round: the pod range is inside the service range.
  variables {
    pod_cidr = "172.16.200.0/24"
  }

  expect_failures = [var.service_cidr]
}

run "accepts_adjacent_ranges" {
  command = plan

  # Neighbours, not overlapping: 172.16.0.0/16 ends where 172.17.0.0/16 begins.
  variables {
    pod_cidr = "172.17.0.0/16"
  }
}

run "rejects_dns_ip_outside_service_cidr" {
  command = plan

  variables {
    dns_service_ip = "10.0.0.10"
  }

  expect_failures = [var.dns_service_ip]
}

run "rejects_dns_ip_network_address" {
  command = plan

  variables {
    dns_service_ip = "172.16.0.0"
  }

  expect_failures = [var.dns_service_ip]
}

run "rejects_dns_ip_first_address" {
  command = plan

  variables {
    dns_service_ip = "172.16.0.1"
  }

  expect_failures = [var.dns_service_ip]
}

# ===========================================================================
# 3. Identities
# ===========================================================================

run "rejects_same_identity_for_both_roles" {
  command = plan

  variables {
    kubelet_identity_id = "/subscriptions/00000000-0000-0000-0000-000000000000/resourceGroups/rg-test-dev-eus2/providers/Microsoft.ManagedIdentity/userAssignedIdentities/id-aks-cp-dev-eus2"
  }

  expect_failures = [var.kubelet_identity_id]
}

run "rejects_subnet_id_as_control_plane_identity" {
  command = plan

  variables {
    control_plane_identity_id = "/subscriptions/00000000-0000-0000-0000-000000000000/resourceGroups/rg-test-dev-eus2/providers/Microsoft.Network/virtualNetworks/vnet-test-dev-eus2/subnets/snet-aks"
  }

  expect_failures = [var.control_plane_identity_id]
}

run "rejects_name_as_kubelet_client_id" {
  command = plan

  variables {
    kubelet_identity_client_id = "id-aks-kubelet-dev-eus2"
  }

  expect_failures = [var.kubelet_identity_client_id]
}

run "rejects_uppercase_kubelet_object_id" {
  command = plan

  variables {
    kubelet_identity_object_id = "ABCDEF00-2222-2222-2222-222222222222"
  }

  expect_failures = [var.kubelet_identity_object_id]
}

# ===========================================================================
# 4. Security
# ===========================================================================

run "authorized_ip_ranges_are_passed_through" {
  command = plan

  variables {
    api_server_authorized_ip_ranges = ["203.0.113.10/32", "198.51.100.0/24"]
  }

  assert {
    condition     = azurerm_kubernetes_cluster.this.api_server_access_profile[0].authorized_ip_ranges == toset(["203.0.113.10/32", "198.51.100.0/24"])
    error_message = "Authorized IP ranges were not passed through."
  }
}

run "rejects_invalid_authorized_ip_range" {
  command = plan

  variables {
    api_server_authorized_ip_ranges = ["not-an-ip"]
  }

  expect_failures = [var.api_server_authorized_ip_ranges]
}

# ===========================================================================
# 5. Node pool and cost
# ===========================================================================

run "rejects_node_pool_name_with_dash" {
  command = plan

  variables {
    node_pool_name = "sys-pool"
  }

  expect_failures = [var.node_pool_name]
}

run "rejects_13_character_node_pool_name" {
  command = plan

  variables {
    node_pool_name = "systempool123"
  }

  expect_failures = [var.node_pool_name]
}

run "rejects_short_vm_size_name" {
  command = plan

  variables {
    node_vm_size = "B2s"
  }

  expect_failures = [var.node_vm_size]
}

run "rejects_os_disk_below_30_gb" {
  command = plan

  variables {
    os_disk_size_gb = 20
  }

  expect_failures = [var.os_disk_size_gb]
}

run "system_only_arm64_pool" {
  command = plan

  variables {
    node_vm_size                 = "Standard_D2pls_v7"
    os_disk_size_gb              = 30
    only_critical_addons_enabled = true
  }

  assert {
    condition     = azurerm_kubernetes_cluster.this.default_node_pool[0].only_critical_addons_enabled == true
    error_message = "only_critical_addons_enabled was not passed through."
  }

  assert {
    condition     = azurerm_kubernetes_cluster.this.default_node_pool[0].vm_size == "Standard_D2pls_v7" && azurerm_kubernetes_cluster.this.default_node_pool[0].os_disk_size_gb == 30
    error_message = "VM size or OS disk size was not passed through."
  }
}

run "node_count_is_passed_through" {
  command = plan

  variables {
    node_count = 2
  }

  assert {
    condition     = azurerm_kubernetes_cluster.this.default_node_pool[0].node_count == 2
    error_message = "node_count was not passed through."
  }
}

run "rejects_zero_node_count" {
  command = plan

  variables {
    node_count = 0
  }

  expect_failures = [var.node_count]
}

run "rejects_fractional_node_count" {
  command = plan

  variables {
    node_count = 1.5
  }

  expect_failures = [var.node_count]
}

run "accepts_three_zones" {
  command = plan

  variables {
    zones = ["1", "2", "3"]
  }

  assert {
    condition     = azurerm_kubernetes_cluster.this.default_node_pool[0].zones == toset(["1", "2", "3"])
    error_message = "Zones were not passed through."
  }
}

run "rejects_zone_4" {
  command = plan

  variables {
    zones = ["4"]
  }

  expect_failures = [var.zones]
}

# ===========================================================================
# 6. Upgrades
# ===========================================================================

run "accepts_minor_kubernetes_version" {
  command = plan

  variables {
    kubernetes_version = "1.33"
  }

  assert {
    condition     = azurerm_kubernetes_cluster.this.kubernetes_version == "1.33" && azurerm_kubernetes_cluster.this.default_node_pool[0].orchestrator_version == "1.33"
    error_message = "kubernetes_version must reach both the cluster and the node pool."
  }
}

run "rejects_patch_kubernetes_version" {
  command = plan

  variables {
    kubernetes_version = "1.33.4"
  }

  expect_failures = [var.kubernetes_version]
}

run "rejects_unknown_maintenance_day" {
  command = plan

  variables {
    maintenance_day = "Funday"
  }

  expect_failures = [var.maintenance_day]
}

run "rejects_12_hour_start_time" {
  command = plan

  variables {
    maintenance_start_time = "3am"
  }

  expect_failures = [var.maintenance_start_time]
}

run "rejects_time_zone_name_as_offset" {
  command = plan

  variables {
    maintenance_utc_offset = "PST"
  }

  expect_failures = [var.maintenance_utc_offset]
}
