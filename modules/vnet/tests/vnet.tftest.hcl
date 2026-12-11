# Tests for the vnet module. Run from modules/vnet with: terraform test
#
# mock_provider replaces the real azurerm provider with a fake one, so these
# tests never contact Azure, need no login and cost nothing.
mock_provider "azurerm" {}

# Valid defaults shared by every run below; each run overrides only what it tests.
variables {
  name                = "vnet-test-dev-eus2"
  resource_group_name = "rg-test-dev-eus2"
  location            = "eastus2"
  address_space       = ["10.10.0.0/16"]
}

# ---------------------------------------------------------------------------
# Happy path
# ---------------------------------------------------------------------------

run "valid_inputs_are_passed_through" {
  command = plan

  assert {
    condition     = azurerm_virtual_network.this.name == "vnet-test-dev-eus2"
    error_message = "VNet name was not passed through."
  }

  assert {
    condition     = azurerm_virtual_network.this.address_space == toset(["10.10.0.0/16"])
    error_message = "Address space was not passed through."
  }

  assert {
    condition     = azurerm_virtual_network.this.tags["managed_by"] == "terraform"
    error_message = "The managed_by = terraform tag must always be added."
  }
}

run "caller_tags_kept_but_managed_by_cannot_be_overridden" {
  command = plan

  variables {
    tags = { environment = "dev", managed_by = "portal" }
  }

  assert {
    condition     = azurerm_virtual_network.this.tags["environment"] == "dev"
    error_message = "Caller tags must be kept."
  }

  assert {
    condition     = azurerm_virtual_network.this.tags["managed_by"] == "terraform"
    error_message = "The module's managed_by tag must win over the caller's."
  }
}

run "name_of_64_characters_is_allowed" {
  command = plan

  variables {
    name = join("", [for i in range(64) : "a"])
  }
}

# ---------------------------------------------------------------------------
# Validation rules: each run feeds one bad input and expects that rule to fail
# ---------------------------------------------------------------------------

run "rejects_name_of_65_characters" {
  command = plan

  variables {
    name = join("", [for i in range(65) : "a"])
  }

  expect_failures = [var.name]
}

run "rejects_name_starting_with_hyphen" {
  command = plan

  variables {
    name = "-vnet-test"
  }

  expect_failures = [var.name]
}

run "rejects_name_ending_with_period" {
  command = plan

  variables {
    name = "vnet-test."
  }

  expect_failures = [var.name]
}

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

run "rejects_empty_address_space" {
  command = plan

  variables {
    address_space = []
  }

  expect_failures = [var.address_space]
}

run "rejects_invalid_cidr_prefix" {
  command = plan

  variables {
    address_space = ["10.10.0.0/33"]
  }

  expect_failures = [var.address_space]
}

run "rejects_address_without_prefix" {
  command = plan

  variables {
    address_space = ["10.10.0.0"]
  }

  expect_failures = [var.address_space]
}

run "rejects_invalid_dns_server_ip" {
  command = plan

  variables {
    dns_servers = ["10.10.0.300"]
  }

  expect_failures = [var.dns_servers]
}
