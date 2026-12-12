# Tests for the route-table module. Run from modules/route-table with: terraform test
#
# mock_provider replaces the real azurerm provider with a fake one, so these
# tests never contact Azure, need no login and cost nothing.
mock_provider "azurerm" {}

# Valid defaults shared by every run below; each run overrides only what it tests.
variables {
  name                = "rt-aks-dev-eus2"
  resource_group_name = "rg-test-dev-eus2"
  location            = "eastus2"
}

# ---------------------------------------------------------------------------
# Happy path
# ---------------------------------------------------------------------------

run "valid_inputs_are_passed_through" {
  command = plan

  assert {
    condition     = azurerm_route_table.this.name == "rt-aks-dev-eus2"
    error_message = "Route table name was not passed through."
  }

  assert {
    condition     = azurerm_route_table.this.resource_group_name == "rg-test-dev-eus2"
    error_message = "Resource group name was not passed through."
  }

  assert {
    condition     = azurerm_route_table.this.location == "eastus2"
    error_message = "Location was not passed through."
  }

  assert {
    condition     = azurerm_route_table.this.tags["managed_by"] == "terraform"
    error_message = "The managed_by = terraform tag must always be added."
  }
}

run "caller_tags_kept_but_managed_by_cannot_be_overridden" {
  command = plan

  variables {
    tags = { environment = "dev", managed_by = "portal" }
  }

  assert {
    condition     = azurerm_route_table.this.tags["environment"] == "dev"
    error_message = "Caller tags must be kept."
  }

  assert {
    condition     = azurerm_route_table.this.tags["managed_by"] == "terraform"
    error_message = "The module's managed_by tag must win over the caller's."
  }
}

# ---------------------------------------------------------------------------
# BGP route propagation
# ---------------------------------------------------------------------------

run "bgp_propagation_defaults_to_true" {
  command = plan

  assert {
    condition     = azurerm_route_table.this.bgp_route_propagation_enabled == true
    error_message = "bgp_route_propagation_enabled should default to true (Azure's default)."
  }
}

run "bgp_propagation_false_is_passed_through" {
  command = plan

  variables {
    bgp_route_propagation_enabled = false
  }

  assert {
    condition     = azurerm_route_table.this.bgp_route_propagation_enabled == false
    error_message = "bgp_route_propagation_enabled = false was not passed through."
  }
}

# ---------------------------------------------------------------------------
# Name limits
# ---------------------------------------------------------------------------

run "name_of_one_character_is_allowed" {
  command = plan

  variables {
    name = "a"
  }
}

run "name_of_80_characters_is_allowed" {
  command = plan

  variables {
    name = join("", [for i in range(80) : "a"])
  }
}

run "rejects_name_of_81_characters" {
  command = plan

  variables {
    name = join("", [for i in range(81) : "a"])
  }

  expect_failures = [var.name]
}

run "rejects_name_starting_with_hyphen" {
  command = plan

  variables {
    name = "-rt-aks"
  }

  expect_failures = [var.name]
}

run "rejects_name_ending_with_period" {
  command = plan

  variables {
    name = "rt-aks."
  }

  expect_failures = [var.name]
}

# ---------------------------------------------------------------------------
# Other validation rules
# ---------------------------------------------------------------------------

run "rejects_blank_resource_group_name" {
  command = plan

  variables {
    resource_group_name = "   "
  }

  expect_failures = [var.resource_group_name]
}

run "rejects_long_form_location" {
  command = plan

  variables {
    location = "East US 2"
  }

  expect_failures = [var.location]
}
