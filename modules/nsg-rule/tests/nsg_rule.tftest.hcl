# Tests for the nsg-rule module. Run from modules/nsg-rule with: terraform test
#
# mock_provider replaces the real azurerm provider with a fake one, so these
# tests never contact Azure, need no login and cost nothing.
mock_provider "azurerm" {}

# A valid "allow HTTP from the internet to the AKS subnet" rule, shared by every
# run below; each run overrides only what it tests.
variables {
  name                         = "allow-http-inbound"
  resource_group_name          = "rg-test-dev-eus2"
  network_security_group_name  = "nsg-aks-dev-eus2"
  priority                     = 100
  direction                    = "Inbound"
  access                       = "Allow"
  protocol                     = "Tcp"
  destination_port_ranges      = ["80"]
  source_address_prefixes      = ["Internet"]
  destination_address_prefixes = ["10.10.0.0/24"]
}

# ---------------------------------------------------------------------------
# Happy path and the single-field / list-field choice
# ---------------------------------------------------------------------------

run "valid_inputs_are_passed_through" {
  command = plan

  assert {
    condition     = azurerm_network_security_rule.this.name == "allow-http-inbound"
    error_message = "Rule name was not passed through."
  }

  assert {
    condition     = azurerm_network_security_rule.this.network_security_group_name == "nsg-aks-dev-eus2"
    error_message = "NSG name was not passed through."
  }

  assert {
    condition     = azurerm_network_security_rule.this.priority == 100 && azurerm_network_security_rule.this.direction == "Inbound" && azurerm_network_security_rule.this.access == "Allow" && azurerm_network_security_rule.this.protocol == "Tcp"
    error_message = "Priority, direction, access or protocol was not passed through."
  }
}

run "one_entry_uses_the_single_fields" {
  command = plan

  assert {
    condition     = azurerm_network_security_rule.this.source_port_range == "*"
    error_message = "Default source port * should use the single field."
  }

  assert {
    condition     = azurerm_network_security_rule.this.destination_port_range == "80"
    error_message = "One destination port should use the single field."
  }

  assert {
    condition     = azurerm_network_security_rule.this.source_address_prefix == "Internet"
    error_message = "One source address (a service tag) should use the single field."
  }

  assert {
    condition     = azurerm_network_security_rule.this.destination_address_prefix == "10.10.0.0/24"
    error_message = "One destination address should use the single field."
  }

  assert {
    condition     = azurerm_network_security_rule.this.destination_port_ranges == null && azurerm_network_security_rule.this.source_address_prefixes == null
    error_message = "List fields must be left out when there is only one entry."
  }
}

run "two_entries_use_the_list_fields" {
  command = plan

  variables {
    destination_port_ranges = ["80", "443"]
    source_address_prefixes = ["10.10.0.0/24", "10.10.1.4"]
  }

  assert {
    condition     = toset(azurerm_network_security_rule.this.destination_port_ranges) == toset(["80", "443"])
    error_message = "Two destination ports should use the list field."
  }

  assert {
    condition     = toset(azurerm_network_security_rule.this.source_address_prefixes) == toset(["10.10.0.0/24", "10.10.1.4"])
    error_message = "Two source addresses should use the list field."
  }

  assert {
    condition     = azurerm_network_security_rule.this.destination_port_range == null && azurerm_network_security_rule.this.source_address_prefix == null
    error_message = "Single fields must be left out when there are two or more entries."
  }
}

run "description_is_passed_through" {
  command = plan

  variables {
    description = "Lets users reach the demo app over HTTP."
  }

  assert {
    condition     = azurerm_network_security_rule.this.description == "Lets users reach the demo app over HTTP."
    error_message = "Description was not passed through."
  }
}

# ---------------------------------------------------------------------------
# Allowed edge values
# ---------------------------------------------------------------------------

run "priority_100_and_4096_are_allowed" {
  command = plan

  variables {
    priority = 4096
  }
}

run "port_1_and_65535_are_allowed" {
  command = plan

  variables {
    destination_port_ranges = ["1", "65535"]
  }
}

run "port_range_is_allowed" {
  command = plan

  variables {
    destination_port_ranges = ["8000-8080"]
  }
}

run "any_port_and_any_address_are_allowed" {
  command = plan

  variables {
    destination_port_ranges      = ["*"]
    destination_address_prefixes = ["*"]
  }
}

run "regional_service_tag_is_allowed" {
  command = plan

  variables {
    direction                    = "Outbound"
    source_address_prefixes      = ["VirtualNetwork"]
    destination_address_prefixes = ["Storage.EastUS2"]
    destination_port_ranges      = ["443"]
  }
}

run "icmp_and_deny_are_allowed" {
  command = plan

  variables {
    protocol = "Icmp"
    access   = "Deny"
  }
}

# ---------------------------------------------------------------------------
# Rejected values
# ---------------------------------------------------------------------------

run "rejects_priority_99" {
  command = plan

  variables {
    priority = 99
  }

  expect_failures = [var.priority]
}

run "rejects_priority_4097" {
  command = plan

  variables {
    priority = 4097
  }

  expect_failures = [var.priority]
}

run "rejects_fractional_priority" {
  command = plan

  variables {
    priority = 100.5
  }

  expect_failures = [var.priority]
}

run "rejects_lowercase_direction" {
  command = plan

  variables {
    direction = "inbound"
  }

  expect_failures = [var.direction]
}

run "rejects_unknown_access" {
  command = plan

  variables {
    access = "Permit"
  }

  expect_failures = [var.access]
}

run "rejects_unknown_protocol" {
  command = plan

  variables {
    protocol = "Http"
  }

  expect_failures = [var.protocol]
}

run "rejects_port_0" {
  command = plan

  variables {
    destination_port_ranges = ["0"]
  }

  expect_failures = [var.destination_port_ranges]
}

run "rejects_port_65536" {
  command = plan

  variables {
    destination_port_ranges = ["65536"]
  }

  expect_failures = [var.destination_port_ranges]
}

run "rejects_backwards_port_range" {
  command = plan

  variables {
    destination_port_ranges = ["8080-8000"]
  }

  expect_failures = [var.destination_port_ranges]
}

run "rejects_non_numeric_port" {
  command = plan

  variables {
    destination_port_ranges = ["http"]
  }

  expect_failures = [var.destination_port_ranges]
}

run "rejects_any_port_mixed_with_others" {
  command = plan

  variables {
    destination_port_ranges = ["*", "443"]
  }

  expect_failures = [var.destination_port_ranges]
}

run "rejects_bad_source_port" {
  command = plan

  variables {
    source_port_ranges = ["70000"]
  }

  expect_failures = [var.source_port_ranges]
}

run "rejects_empty_destination_ports" {
  command = plan

  variables {
    destination_port_ranges = []
  }

  expect_failures = [var.destination_port_ranges]
}

run "rejects_service_tag_mixed_with_cidr" {
  command = plan

  variables {
    source_address_prefixes = ["Internet", "10.0.0.0/8"]
  }

  expect_failures = [var.source_address_prefixes]
}

run "rejects_invalid_cidr_address" {
  command = plan

  variables {
    destination_address_prefixes = ["10.10.0.0/33"]
  }

  expect_failures = [var.destination_address_prefixes]
}

run "rejects_empty_source_addresses" {
  command = plan

  variables {
    source_address_prefixes = []
  }

  expect_failures = [var.source_address_prefixes]
}

run "rejects_description_over_140_characters" {
  command = plan

  variables {
    description = join("", [for i in range(141) : "a"])
  }

  expect_failures = [var.description]
}

run "rejects_blank_nsg_name" {
  command = plan

  variables {
    network_security_group_name = " "
  }

  expect_failures = [var.network_security_group_name]
}

run "rejects_name_ending_with_period" {
  command = plan

  variables {
    name = "allow-http."
  }

  expect_failures = [var.name]
}
