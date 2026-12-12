# Tests for the subnet module. Run from modules/subnet with: terraform test
#
# mock_provider replaces the real azurerm provider with a fake one, so these
# tests never contact Azure, need no login and cost nothing.
mock_provider "azurerm" {}

# Valid defaults shared by every run below; each run overrides only what it tests.
variables {
  name                 = "snet-aks-dev-eus2"
  resource_group_name  = "rg-test-dev-eus2"
  virtual_network_name = "vnet-test-dev-eus2"
  vnet_address_space   = ["10.10.0.0/16"]
  address_prefixes     = ["10.10.0.0/24"]
}

# ---------------------------------------------------------------------------
# Happy path
# ---------------------------------------------------------------------------

run "valid_inputs_are_passed_through" {
  command = plan

  assert {
    condition     = azurerm_subnet.this.name == "snet-aks-dev-eus2"
    error_message = "Subnet name was not passed through."
  }

  assert {
    condition     = azurerm_subnet.this.virtual_network_name == "vnet-test-dev-eus2"
    error_message = "VNet name was not passed through."
  }

  assert {
    # tolist() makes the right side a list too; a hand-written [...] is a tuple,
    # and == is always false when the two sides have different types.
    condition     = azurerm_subnet.this.address_prefixes == tolist(["10.10.0.0/24"])
    error_message = "Address prefixes were not passed through."
  }
}

run "no_delegation_by_default" {
  command = plan

  assert {
    condition     = length(azurerm_subnet.this.delegation) == 0
    error_message = "No delegation block should be written when delegation is null."
  }
}

run "delegation_written_when_given" {
  command = plan

  variables {
    delegation = {
      name         = "aci"
      service_name = "Microsoft.ContainerInstance/containerGroups"
    }
  }

  assert {
    condition     = length(azurerm_subnet.this.delegation) == 1
    error_message = "Exactly one delegation block should be written."
  }

  assert {
    condition     = azurerm_subnet.this.delegation[0].service_delegation[0].name == "Microsoft.ContainerInstance/containerGroups"
    error_message = "Delegation service name was not passed through."
  }
}

run "service_endpoints_are_passed_through" {
  command = plan

  variables {
    service_endpoints = ["Microsoft.Storage", "Microsoft.KeyVault"]
  }

  assert {
    condition     = contains(azurerm_subnet.this.service_endpoints, "Microsoft.Storage") && contains(azurerm_subnet.this.service_endpoints, "Microsoft.KeyVault")
    error_message = "Service endpoints were not passed through."
  }
}

# ---------------------------------------------------------------------------
# The "fits inside the VNet" rule
# ---------------------------------------------------------------------------

run "subnet_inside_vnet_is_allowed" {
  command = plan

  variables {
    address_prefixes = ["10.10.1.0/24"]
  }
}

run "subnet_same_size_as_vnet_is_allowed" {
  command = plan

  variables {
    address_prefixes = ["10.10.0.0/16"]
  }
}

run "subnet_in_second_vnet_range_is_allowed" {
  command = plan

  variables {
    vnet_address_space = ["10.10.0.0/16", "172.16.0.0/20"]
    address_prefixes   = ["172.16.4.0/24"]
  }
}

run "smallest_subnet_29_is_allowed" {
  command = plan

  variables {
    address_prefixes = ["10.10.0.0/29"]
  }
}

run "rejects_subnet_outside_vnet" {
  command = plan

  variables {
    address_prefixes = ["10.20.1.0/24"]
  }

  expect_failures = [var.address_prefixes]
}

run "rejects_subnet_bigger_than_vnet" {
  command = plan

  variables {
    address_prefixes = ["10.10.0.0/15"]
  }

  expect_failures = [var.address_prefixes]
}

run "rejects_when_one_of_two_prefixes_is_outside" {
  command = plan

  variables {
    address_prefixes = ["10.10.1.0/24", "10.20.1.0/24"]
  }

  expect_failures = [var.address_prefixes]
}

# ---------------------------------------------------------------------------
# Other validation rules
# ---------------------------------------------------------------------------

run "rejects_subnet_smaller_than_29" {
  command = plan

  variables {
    address_prefixes = ["10.10.0.0/30"]
  }

  expect_failures = [var.address_prefixes]
}

run "rejects_invalid_cidr" {
  command = plan

  variables {
    address_prefixes = ["10.10.0.0/33"]
  }

  expect_failures = [var.address_prefixes]
}

run "rejects_empty_address_prefixes" {
  command = plan

  variables {
    address_prefixes = []
  }

  expect_failures = [var.address_prefixes]
}

run "rejects_empty_vnet_address_space" {
  command = plan

  variables {
    vnet_address_space = []
  }

  # Only the VNet rule reports a failure. The fits-inside rule on address_prefixes
  # depends on vnet_address_space, and Terraform does not run rules that depend
  # on a variable that has already failed its own validation.
  expect_failures = [var.vnet_address_space]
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

run "rejects_name_ending_with_period" {
  command = plan

  variables {
    name = "snet-aks."
  }

  expect_failures = [var.name]
}

run "rejects_blank_resource_group_name" {
  command = plan

  variables {
    resource_group_name = "  "
  }

  expect_failures = [var.resource_group_name]
}

run "rejects_blank_virtual_network_name" {
  command = plan

  variables {
    virtual_network_name = ""
  }

  expect_failures = [var.virtual_network_name]
}

run "rejects_bad_service_endpoint" {
  command = plan

  variables {
    service_endpoints = ["Storage"]
  }

  expect_failures = [var.service_endpoints]
}

run "rejects_bad_delegation_service_name" {
  command = plan

  variables {
    delegation = {
      name         = "aci"
      service_name = "ContainerInstance"
    }
  }

  expect_failures = [var.delegation]
}
