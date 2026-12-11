# Tests for the resource-group module. Run from modules/resource-group with: terraform test
#
# mock_provider replaces the real azurerm provider with a fake one, so these
# tests never contact Azure, need no login and cost nothing.
mock_provider "azurerm" {}

# Valid defaults shared by every run below; each run overrides only what it tests.
variables {
  name     = "rg-test-dev-eus2"
  location = "eastus2"
}

# ---------------------------------------------------------------------------
# Happy path
# ---------------------------------------------------------------------------

run "valid_inputs_are_passed_through" {
  command = plan

  assert {
    condition     = azurerm_resource_group.this.name == "rg-test-dev-eus2"
    error_message = "Resource group name was not passed through."
  }

  assert {
    condition     = azurerm_resource_group.this.location == "eastus2"
    error_message = "Location was not passed through."
  }

  assert {
    condition     = azurerm_resource_group.this.tags["managed_by"] == "terraform"
    error_message = "The managed_by = terraform tag must always be added."
  }
}

run "caller_tags_kept_but_managed_by_cannot_be_overridden" {
  command = plan

  variables {
    tags = { environment = "dev", managed_by = "portal" }
  }

  assert {
    condition     = azurerm_resource_group.this.tags["environment"] == "dev"
    error_message = "Caller tags must be kept."
  }

  assert {
    condition     = azurerm_resource_group.this.tags["managed_by"] == "terraform"
    error_message = "The module's managed_by tag must win over the caller's."
  }
}

run "name_of_90_characters_is_allowed" {
  command = plan

  variables {
    name = join("", [for i in range(90) : "a"])
  }
}

run "name_with_all_allowed_symbols_is_allowed" {
  command = plan

  variables {
    name = "rg_test-(dev).eus2"
  }
}

run "name_of_one_character_is_allowed" {
  command = plan

  variables {
    name = "a"
  }
}

# ---------------------------------------------------------------------------
# Validation rules: each run feeds one bad input and expects that rule to fail
# ---------------------------------------------------------------------------

run "rejects_name_of_91_characters" {
  command = plan

  variables {
    name = join("", [for i in range(91) : "a"])
  }

  expect_failures = [var.name]
}

run "rejects_empty_name" {
  command = plan

  variables {
    name = ""
  }

  expect_failures = [var.name]
}

run "rejects_name_ending_with_period" {
  command = plan

  variables {
    name = "rg-test."
  }

  expect_failures = [var.name]
}

run "rejects_name_with_invalid_character" {
  command = plan

  variables {
    name = "rg#test"
  }

  expect_failures = [var.name]
}

run "rejects_name_with_space" {
  command = plan

  variables {
    name = "rg test"
  }

  expect_failures = [var.name]
}

run "rejects_long_form_location" {
  command = plan

  variables {
    location = "East US 2"
  }

  expect_failures = [var.location]
}

run "rejects_location_with_hyphen" {
  command = plan

  variables {
    location = "east-us-2"
  }

  expect_failures = [var.location]
}
