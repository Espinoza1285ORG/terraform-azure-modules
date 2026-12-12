# Tests for the subnet-nsg-association module. Run from
# modules/subnet-nsg-association with: terraform test
#
# mock_provider replaces the real azurerm provider with a fake one, so these
# tests never contact Azure, need no login and cost nothing. The IDs below are
# made up (all-zero subscription GUID) and point at nothing real.
mock_provider "azurerm" {}

# Valid defaults shared by every run below; each run overrides only what it tests.
variables {
  subnet_id                 = "/subscriptions/00000000-0000-0000-0000-000000000000/resourceGroups/rg-test-dev-eus2/providers/Microsoft.Network/virtualNetworks/vnet-test-dev-eus2/subnets/snet-aks-dev-eus2"
  network_security_group_id = "/subscriptions/00000000-0000-0000-0000-000000000000/resourceGroups/rg-test-dev-eus2/providers/Microsoft.Network/networkSecurityGroups/nsg-aks-dev-eus2"
}

# ---------------------------------------------------------------------------
# Happy path
# ---------------------------------------------------------------------------

run "both_ids_are_passed_through" {
  command = plan

  assert {
    condition     = azurerm_subnet_network_security_group_association.this.subnet_id == var.subnet_id
    error_message = "Subnet ID was not passed through."
  }

  assert {
    condition     = azurerm_subnet_network_security_group_association.this.network_security_group_id == var.network_security_group_id
    error_message = "NSG ID was not passed through."
  }
}

# azurerm 4.x rejects IDs without the exact "resourceGroups" capitals, so the
# module must reject them too, with a clearer message, before the provider sees them.
run "rejects_lowercase_resource_groups_segment" {
  command = plan

  variables {
    subnet_id                 = "/subscriptions/00000000-0000-0000-0000-000000000000/resourcegroups/rg-test-dev-eus2/providers/microsoft.network/virtualnetworks/vnet-test-dev-eus2/subnets/snet-aks-dev-eus2"
    network_security_group_id = "/subscriptions/00000000-0000-0000-0000-000000000000/resourcegroups/rg-test-dev-eus2/providers/microsoft.network/networksecuritygroups/nsg-aks-dev-eus2"
  }

  expect_failures = [var.subnet_id, var.network_security_group_id]
}

# ---------------------------------------------------------------------------
# Wrong kind of resource
# ---------------------------------------------------------------------------

run "rejects_route_table_id_as_nsg" {
  command = plan

  variables {
    network_security_group_id = "/subscriptions/00000000-0000-0000-0000-000000000000/resourceGroups/rg-test-dev-eus2/providers/Microsoft.Network/routeTables/rt-aks-dev-eus2"
  }

  expect_failures = [var.network_security_group_id]
}

run "rejects_vnet_id_as_subnet" {
  command = plan

  variables {
    subnet_id = "/subscriptions/00000000-0000-0000-0000-000000000000/resourceGroups/rg-test-dev-eus2/providers/Microsoft.Network/virtualNetworks/vnet-test-dev-eus2"
  }

  expect_failures = [var.subnet_id]
}

run "rejects_nsg_id_as_subnet" {
  command = plan

  variables {
    subnet_id = "/subscriptions/00000000-0000-0000-0000-000000000000/resourceGroups/rg-test-dev-eus2/providers/Microsoft.Network/networkSecurityGroups/nsg-aks-dev-eus2"
  }

  expect_failures = [var.subnet_id]
}

# ---------------------------------------------------------------------------
# Malformed IDs
# ---------------------------------------------------------------------------

run "rejects_bad_subscription_guid" {
  command = plan

  variables {
    network_security_group_id = "/subscriptions/not-a-guid/resourceGroups/rg-test-dev-eus2/providers/Microsoft.Network/networkSecurityGroups/nsg-aks-dev-eus2"
  }

  expect_failures = [var.network_security_group_id]
}

run "rejects_trailing_slash" {
  command = plan

  variables {
    subnet_id = "/subscriptions/00000000-0000-0000-0000-000000000000/resourceGroups/rg-test-dev-eus2/providers/Microsoft.Network/virtualNetworks/vnet-test-dev-eus2/subnets/snet-aks-dev-eus2/"
  }

  expect_failures = [var.subnet_id]
}

run "rejects_name_instead_of_id" {
  command = plan

  variables {
    network_security_group_id = "nsg-aks-dev-eus2"
  }

  expect_failures = [var.network_security_group_id]
}

run "rejects_empty_subnet_id" {
  command = plan

  variables {
    subnet_id = ""
  }

  expect_failures = [var.subnet_id]
}
