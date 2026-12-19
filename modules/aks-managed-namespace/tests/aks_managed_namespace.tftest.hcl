# Tests for the aks-managed-namespace module. Run from modules/aks-managed-namespace with: terraform test
#
# mock_provider replaces the real azapi provider with a fake one, so these
# tests never contact Azure, need no login and cost nothing. The real REST body
# is checked against Azure's schema by azapi when the module is planned for real.
mock_provider "azapi" {}

variables {
  location   = "eastus2"
  name       = "python-demo-app"
  cluster_id = "/subscriptions/00000000-0000-0000-0000-000000000000/resourceGroups/rg-test-dev-eus2/providers/Microsoft.ContainerService/managedClusters/aks-test-dev-eus2"
}

# ---------------------------------------------------------------------------
# Happy path
# ---------------------------------------------------------------------------

run "safe_defaults" {
  command = plan

  assert {
    condition     = azapi_resource.this.name == "python-demo-app"
    error_message = "Namespace name was not passed through."
  }

  assert {
    condition     = azapi_resource.this.parent_id == var.cluster_id
    error_message = "The namespace must be created inside the given cluster."
  }

  assert {
    condition     = azapi_resource.this.body.properties.adoptionPolicy == "Never"
    error_message = "By default the module must not take over an existing namespace."
  }

  assert {
    condition     = azapi_resource.this.body.properties.deletePolicy == "Delete"
    error_message = "By default deleting the resource should also delete the namespace."
  }

  assert {
    condition     = azapi_resource.this.body.properties.defaultNetworkPolicy.ingress == "AllowAll"
    error_message = "Ingress should default to AllowAll (LoadBalancer services need it)."
  }

  assert {
    condition     = azapi_resource.this.body.properties.defaultResourceQuota.cpuLimit == "1"
    error_message = "Default CPU limit quota should be 1 core."
  }

  assert {
    condition     = azapi_resource.this.tags["managed_by"] == "terraform"
    error_message = "managed_by tag is missing."
  }
}

run "custom_labels_and_quota" {
  command = plan

  variables {
    labels         = { "pod-security.kubernetes.io/enforce" = "restricted" }
    resource_quota = { cpu_limit = "2", memory_limit = "2Gi" }
    tags           = { environment = "dev", managed_by = "someone-else" }
  }

  assert {
    condition     = azapi_resource.this.body.properties.labels["pod-security.kubernetes.io/enforce"] == "restricted"
    error_message = "Labels were not passed through."
  }

  assert {
    condition     = azapi_resource.this.body.properties.defaultResourceQuota.memoryLimit == "2Gi"
    error_message = "Custom memory limit was not passed through."
  }

  assert {
    condition     = azapi_resource.this.body.properties.defaultResourceQuota.cpuRequest == "500m"
    error_message = "Quota fields not set should keep their defaults."
  }

  assert {
    condition     = azapi_resource.this.tags["managed_by"] == "terraform" && azapi_resource.this.tags["environment"] == "dev"
    error_message = "The module's managed_by tag must win; caller tags must be kept."
  }
}

# ---------------------------------------------------------------------------
# Validation rules
# ---------------------------------------------------------------------------

run "rejects_uppercase_name" {
  command = plan

  variables {
    name = "Python-Demo-App"
  }

  expect_failures = [var.name]
}

run "rejects_reserved_name" {
  command = plan

  variables {
    name = "kube-system"
  }

  expect_failures = [var.name]
}

run "rejects_non_aks_cluster_id" {
  command = plan

  variables {
    cluster_id = "/subscriptions/00000000-0000-0000-0000-000000000000/resourceGroups/rg-test-dev-eus2/providers/Microsoft.ContainerRegistry/registries/acrtest"
  }

  expect_failures = [var.cluster_id]
}

run "rejects_bad_cpu_value" {
  command = plan

  variables {
    resource_quota = { cpu_limit = "one core" }
  }

  expect_failures = [var.resource_quota]
}

run "rejects_bad_memory_value" {
  command = plan

  variables {
    resource_quota = { memory_limit = "1GB" }
  }

  expect_failures = [var.resource_quota]
}

run "rejects_unknown_ingress_policy" {
  command = plan

  variables {
    ingress_policy = "Open"
  }

  expect_failures = [var.ingress_policy]
}

run "rejects_unknown_delete_policy" {
  command = plan

  variables {
    delete_policy = "Archive"
  }

  expect_failures = [var.delete_policy]
}

run "location_is_passed_through" {
  command = plan

  assert {
    condition     = azapi_resource.this.location == "eastus2"
    error_message = "location must be sent: Azure rejects a managed namespace without it."
  }
}
