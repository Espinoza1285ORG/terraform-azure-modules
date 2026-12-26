# Tests for the aks-node-pool module. Run from modules/aks-node-pool with:
# terraform test. The mock provider never contacts Azure and costs nothing.
mock_provider "azurerm" {}

variables {
  name           = "apppool"
  cluster_id     = "/subscriptions/00000000-0000-0000-0000-000000000000/resourceGroups/rg-test-dev-eus2/providers/Microsoft.ContainerService/managedClusters/aks-test-dev-eus2"
  vnet_subnet_id = "/subscriptions/00000000-0000-0000-0000-000000000000/resourceGroups/rg-test-dev-eus2/providers/Microsoft.Network/virtualNetworks/vnet-test-dev-eus2/subnets/snet-aks"
  vm_size        = "Standard_D2pls_v7"
}

run "defaults_are_applied" {
  command = plan

  assert {
    condition     = azurerm_kubernetes_cluster_node_pool.this.mode == "User" && azurerm_kubernetes_cluster_node_pool.this.priority == "Regular"
    error_message = "The pool must be a Regular (not Spot) User pool."
  }

  assert {
    condition     = azurerm_kubernetes_cluster_node_pool.this.node_count == 1 && azurerm_kubernetes_cluster_node_pool.this.auto_scaling_enabled == false
    error_message = "The pool should have 1 fixed node and no autoscaler."
  }

  assert {
    condition     = azurerm_kubernetes_cluster_node_pool.this.os_disk_type == "Managed" && azurerm_kubernetes_cluster_node_pool.this.os_disk_size_gb == 64
    error_message = "OS disk should be Managed and default to 64 GB."
  }

  assert {
    condition     = azurerm_kubernetes_cluster_node_pool.this.temporary_name_for_rotation == "tmpapppool"
    error_message = "The rotation pool name is wrong."
  }

  assert {
    condition     = azurerm_kubernetes_cluster_node_pool.this.upgrade_settings[0].max_surge == "1"
    error_message = "max_surge must be 1."
  }

  assert {
    condition     = azurerm_kubernetes_cluster_node_pool.this.tags["managed_by"] == "terraform"
    error_message = "managed_by tag was not added."
  }
}

run "labels_and_taints_are_passed_through" {
  command = plan

  variables {
    name        = "obspool"
    node_labels = { workload = "observability" }
    node_taints = ["workload=observability:NoSchedule"]
  }

  assert {
    condition     = azurerm_kubernetes_cluster_node_pool.this.node_labels["workload"] == "observability" && length(azurerm_kubernetes_cluster_node_pool.this.node_labels) == 1
    error_message = "node_labels were not passed through."
  }

  assert {
    condition     = length(azurerm_kubernetes_cluster_node_pool.this.node_taints) == 1 && azurerm_kubernetes_cluster_node_pool.this.node_taints[0] == "workload=observability:NoSchedule"
    error_message = "node_taints were not passed through."
  }
}

run "inputs_are_passed_through" {
  command = plan

  variables {
    node_count         = 2
    os_disk_size_gb    = 30
    zones              = ["1", "2"]
    kubernetes_version = "1.36"
    tags               = { environment = "dev", managed_by = "portal" }
  }

  assert {
    condition     = azurerm_kubernetes_cluster_node_pool.this.vm_size == "Standard_D2pls_v7" && azurerm_kubernetes_cluster_node_pool.this.node_count == 2 && azurerm_kubernetes_cluster_node_pool.this.os_disk_size_gb == 30
    error_message = "Sizing was not passed through."
  }

  assert {
    condition     = azurerm_kubernetes_cluster_node_pool.this.kubernetes_cluster_id == var.cluster_id && azurerm_kubernetes_cluster_node_pool.this.vnet_subnet_id == var.vnet_subnet_id
    error_message = "Cluster or subnet ID was not passed through."
  }

  assert {
    condition     = azurerm_kubernetes_cluster_node_pool.this.zones == toset(["1", "2"]) && azurerm_kubernetes_cluster_node_pool.this.orchestrator_version == "1.36"
    error_message = "Zones or Kubernetes version were not passed through."
  }

  assert {
    condition     = azurerm_kubernetes_cluster_node_pool.this.tags["environment"] == "dev" && azurerm_kubernetes_cluster_node_pool.this.tags["managed_by"] == "terraform"
    error_message = "Caller tags must be kept, but managed_by must always be terraform."
  }
}

run "rejects_name_with_dash" {
  command = plan

  variables {
    name = "app-pool"
  }

  expect_failures = [var.name]
}

run "rejects_13_character_name" {
  command = plan

  variables {
    name = "apppool123456"
  }

  expect_failures = [var.name]
}

run "rejects_cluster_name_as_id" {
  command = plan

  variables {
    cluster_id = "aks-test-dev-eus2"
  }

  expect_failures = [var.cluster_id]
}

run "rejects_vnet_id_as_subnet_id" {
  command = plan

  variables {
    vnet_subnet_id = "/subscriptions/00000000-0000-0000-0000-000000000000/resourceGroups/rg-test-dev-eus2/providers/Microsoft.Network/virtualNetworks/vnet-test-dev-eus2"
  }

  expect_failures = [var.vnet_subnet_id]
}

run "rejects_short_vm_size_name" {
  command = plan

  variables {
    vm_size = "D2pls_v7"
  }

  expect_failures = [var.vm_size]
}

run "rejects_zero_node_count" {
  command = plan

  variables {
    node_count = 0
  }

  expect_failures = [var.node_count]
}

run "rejects_os_disk_below_30_gb" {
  command = plan

  variables {
    os_disk_size_gb = 20
  }

  expect_failures = [var.os_disk_size_gb]
}

run "rejects_zone_4" {
  command = plan

  variables {
    zones = ["4"]
  }

  expect_failures = [var.zones]
}

run "rejects_patch_kubernetes_version" {
  command = plan

  variables {
    kubernetes_version = "1.36.1"
  }

  expect_failures = [var.kubernetes_version]
}

run "rejects_taint_without_effect" {
  command = plan

  variables {
    node_taints = ["workload=observability"]
  }

  expect_failures = [var.node_taints]
}

run "rejects_unknown_taint_effect" {
  command = plan

  variables {
    node_taints = ["workload=observability:Never"]
  }

  expect_failures = [var.node_taints]
}

run "rejects_invalid_label_value" {
  command = plan

  variables {
    node_labels = { workload = "observability stack" }
  }

  expect_failures = [var.node_labels]
}

run "rejects_aks_reserved_label" {
  command = plan

  variables {
    node_labels = { "kubernetes.azure.com/mode" = "user" }
  }

  expect_failures = [var.node_labels]
}
