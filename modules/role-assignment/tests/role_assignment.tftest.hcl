# Tests for the role-assignment module. Run from modules/role-assignment with: terraform test
#
# mock_provider replaces the real azurerm provider with a fake one, so these
# tests never contact Azure, need no login and cost nothing. The GUIDs below
# are made-up placeholders, not real subscriptions or identities.
mock_provider "azurerm" {}

# Valid defaults shared by every run below; each run overrides only what it tests.
variables {
  scope                = "/subscriptions/00000000-0000-0000-0000-000000000000/resourceGroups/rg-test-dev-eus2/providers/Microsoft.ContainerRegistry/registries/acrtestdeveus2"
  role_definition_name = "AcrPull"
  principal_id         = "11111111-1111-1111-1111-111111111111"
}

# ---------------------------------------------------------------------------
# Happy path
# ---------------------------------------------------------------------------

run "valid_inputs_are_passed_through" {
  command = plan

  assert {
    condition     = azurerm_role_assignment.this.scope == var.scope
    error_message = "Scope was not passed through."
  }

  assert {
    condition     = azurerm_role_assignment.this.role_definition_name == "AcrPull"
    error_message = "Role name was not passed through."
  }

  assert {
    condition     = azurerm_role_assignment.this.principal_id == "11111111-1111-1111-1111-111111111111"
    error_message = "Principal ID was not passed through."
  }

  assert {
    condition     = azurerm_role_assignment.this.principal_type == "ServicePrincipal"
    error_message = "principal_type should default to ServicePrincipal (managed identities)."
  }
}

run "description_is_passed_through" {
  command = plan

  variables {
    description = "AKS kubelet pulls images from ACR"
  }

  assert {
    condition     = azurerm_role_assignment.this.description == "AKS kubelet pulls images from ACR"
    error_message = "Description was not passed through."
  }
}

# ---------------------------------------------------------------------------
# scope: subscription, resource group and resource (including a child resource)
# ---------------------------------------------------------------------------

run "accepts_subscription_scope" {
  command = plan

  variables {
    scope = "/subscriptions/00000000-0000-0000-0000-000000000000"
  }
}

run "accepts_resource_group_scope" {
  command = plan

  variables {
    scope = "/subscriptions/00000000-0000-0000-0000-000000000000/resourceGroups/rg-test-dev-eus2"
  }
}

run "accepts_child_resource_scope_subnet" {
  command = plan

  variables {
    scope = "/subscriptions/00000000-0000-0000-0000-000000000000/resourceGroups/rg-test-dev-eus2/providers/Microsoft.Network/virtualNetworks/vnet-test/subnets/snet-aks"
  }
}

run "rejects_bare_name_as_scope" {
  command = plan

  variables {
    scope = "acrtestdeveus2"
  }

  expect_failures = [var.scope]
}

run "rejects_lowercase_resource_groups_segment" {
  command = plan

  variables {
    scope = "/subscriptions/00000000-0000-0000-0000-000000000000/resourcegroups/rg-test-dev-eus2"
  }

  expect_failures = [var.scope]
}

run "rejects_scope_without_leading_slash" {
  command = plan

  variables {
    scope = "subscriptions/00000000-0000-0000-0000-000000000000"
  }

  expect_failures = [var.scope]
}

run "rejects_scope_with_trailing_slash" {
  command = plan

  variables {
    scope = "/subscriptions/00000000-0000-0000-0000-000000000000/resourceGroups/rg-test-dev-eus2/"
  }

  expect_failures = [var.scope]
}

# ---------------------------------------------------------------------------
# role_definition_name: blank and the least-privilege guard
# ---------------------------------------------------------------------------

run "rejects_blank_role_name" {
  command = plan

  variables {
    role_definition_name = "   "
  }

  expect_failures = [var.role_definition_name]
}

run "rejects_owner_role" {
  command = plan

  variables {
    role_definition_name = "Owner"
  }

  expect_failures = [var.role_definition_name]
}

run "rejects_user_access_administrator_any_case" {
  command = plan

  variables {
    role_definition_name = "user access ADMINISTRATOR"
  }

  expect_failures = [var.role_definition_name]
}

run "accepts_network_contributor" {
  command = plan

  variables {
    role_definition_name = "Network Contributor"
  }
}

# ---------------------------------------------------------------------------
# principal_id and principal_type
# ---------------------------------------------------------------------------

run "rejects_name_as_principal_id" {
  command = plan

  variables {
    principal_id = "id-aks-kubelet-dev-eus2"
  }

  expect_failures = [var.principal_id]
}

run "rejects_resource_id_as_principal_id" {
  command = plan

  variables {
    principal_id = "/subscriptions/00000000-0000-0000-0000-000000000000/resourceGroups/rg-test-dev-eus2/providers/Microsoft.ManagedIdentity/userAssignedIdentities/id-aks-kubelet-dev-eus2"
  }

  expect_failures = [var.principal_id]
}

run "accepts_group_principal_type" {
  command = plan

  variables {
    principal_type = "Group"
  }

  assert {
    condition     = azurerm_role_assignment.this.principal_type == "Group"
    error_message = "principal_type was not passed through."
  }
}

run "rejects_managed_identity_as_principal_type" {
  command = plan

  variables {
    principal_type = "ManagedIdentity"
  }

  expect_failures = [var.principal_type]
}
