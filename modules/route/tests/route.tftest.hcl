# Tests for the route module. Run from modules/route with: terraform test
#
# mock_provider replaces the real azurerm provider with a fake one, so these
# tests never contact Azure, need no login and cost nothing.
mock_provider "azurerm" {}

# A valid "send all internet-bound traffic straight to the internet" route,
# shared by every run below; each run overrides only what it tests.
variables {
  name                = "internet-egress"
  resource_group_name = "rg-test-dev-eus2"
  route_table_name    = "rt-aks-dev-eus2"
  address_prefix      = "0.0.0.0/0"
  next_hop_type       = "Internet"
}

# ---------------------------------------------------------------------------
# Happy path: three realistic routes
# ---------------------------------------------------------------------------

run "internet_egress_route" {
  command = plan

  assert {
    condition     = azurerm_route.this.name == "internet-egress" && azurerm_route.this.route_table_name == "rt-aks-dev-eus2"
    error_message = "Name or route table name was not passed through."
  }

  assert {
    condition     = azurerm_route.this.address_prefix == "0.0.0.0/0" && azurerm_route.this.next_hop_type == "Internet"
    error_message = "Address prefix or next hop type was not passed through."
  }

  assert {
    condition     = azurerm_route.this.next_hop_in_ip_address == null
    error_message = "No next hop IP should be sent for an Internet route."
  }
}

run "block_prod_route_drops_traffic" {
  command = plan

  variables {
    name           = "block-prod"
    address_prefix = "10.20.0.0/16"
    next_hop_type  = "None"
  }

  assert {
    condition     = azurerm_route.this.address_prefix == "10.20.0.0/16" && azurerm_route.this.next_hop_type == "None"
    error_message = "A None route to the prod range was not passed through."
  }
}

run "firewall_route_sends_ip" {
  command = plan

  variables {
    name                   = "via-firewall"
    next_hop_type          = "VirtualAppliance"
    next_hop_in_ip_address = "10.10.2.4"
  }

  assert {
    condition     = azurerm_route.this.next_hop_type == "VirtualAppliance" && azurerm_route.this.next_hop_in_ip_address == "10.10.2.4"
    error_message = "VirtualAppliance route or its IP was not passed through."
  }
}

# ---------------------------------------------------------------------------
# Destinations (address_prefix)
# ---------------------------------------------------------------------------

run "service_tag_destination_is_allowed" {
  command = plan

  variables {
    address_prefix = "AzureCloud"
  }
}

run "regional_service_tag_destination_is_allowed" {
  command = plan

  variables {
    address_prefix = "Storage.EastUS2"
  }
}

run "rejects_prefix_not_on_network_boundary" {
  command = plan

  variables {
    address_prefix = "10.10.1.5/24"
  }

  expect_failures = [var.address_prefix]
}

run "rejects_invalid_cidr_prefix" {
  command = plan

  variables {
    address_prefix = "10.10.0.0/33"
  }

  expect_failures = [var.address_prefix]
}

run "rejects_empty_address_prefix" {
  command = plan

  variables {
    address_prefix = ""
  }

  expect_failures = [var.address_prefix]
}

# ---------------------------------------------------------------------------
# The cross-variable rule: IP required for VirtualAppliance, forbidden otherwise
# ---------------------------------------------------------------------------

run "rejects_virtual_appliance_without_ip" {
  command = plan

  variables {
    next_hop_type = "VirtualAppliance"
  }

  expect_failures = [var.next_hop_in_ip_address]
}

run "rejects_internet_with_ip" {
  command = plan

  variables {
    next_hop_in_ip_address = "10.10.2.4"
  }

  expect_failures = [var.next_hop_in_ip_address]
}

run "rejects_none_with_ip" {
  command = plan

  variables {
    next_hop_type          = "None"
    next_hop_in_ip_address = "10.10.2.4"
  }

  expect_failures = [var.next_hop_in_ip_address]
}

run "vnet_local_without_ip_is_allowed" {
  command = plan

  variables {
    address_prefix = "10.10.0.0/16"
    next_hop_type  = "VnetLocal"
  }
}

run "virtual_network_gateway_without_ip_is_allowed" {
  command = plan

  variables {
    address_prefix = "192.168.0.0/16"
    next_hop_type  = "VirtualNetworkGateway"
  }
}

run "rejects_invalid_next_hop_ip" {
  command = plan

  variables {
    next_hop_type          = "VirtualAppliance"
    next_hop_in_ip_address = "10.10.2.300"
  }

  expect_failures = [var.next_hop_in_ip_address]
}

# ---------------------------------------------------------------------------
# Other validation rules
# ---------------------------------------------------------------------------

run "rejects_lowercase_next_hop_type" {
  command = plan

  variables {
    next_hop_type = "internet"
  }

  expect_failures = [var.next_hop_type]
}

run "rejects_name_ending_with_period" {
  command = plan

  variables {
    name = "internet-egress."
  }

  expect_failures = [var.name]
}

run "rejects_blank_route_table_name" {
  command = plan

  variables {
    route_table_name = "  "
  }

  expect_failures = [var.route_table_name]
}

run "rejects_blank_resource_group_name" {
  command = plan

  variables {
    resource_group_name = ""
  }

  expect_failures = [var.resource_group_name]
}
