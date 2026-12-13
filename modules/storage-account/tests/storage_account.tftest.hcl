# Tests for the storage-account module. Run from modules/storage-account with: terraform test
#
# mock_provider replaces the real azurerm provider with a fake one, so these
# tests never contact Azure, need no login and cost nothing.
mock_provider "azurerm" {}

# Valid defaults shared by every run below; each run overrides only what it tests.
variables {
  name                = "sttestdeveus2"
  resource_group_name = "rg-test-dev-eus2"
  location            = "eastus2"
}

# ---------------------------------------------------------------------------
# Happy path: inputs passed through and every secure default applied
# ---------------------------------------------------------------------------

run "valid_inputs_are_passed_through" {
  command = plan

  assert {
    condition     = azurerm_storage_account.this.name == "sttestdeveus2"
    error_message = "Storage account name was not passed through."
  }

  assert {
    condition     = azurerm_storage_account.this.resource_group_name == "rg-test-dev-eus2"
    error_message = "Resource group name was not passed through."
  }

  assert {
    condition     = azurerm_storage_account.this.location == "eastus2"
    error_message = "Location was not passed through."
  }

  assert {
    condition     = azurerm_storage_account.this.tags["managed_by"] == "terraform"
    error_message = "managed_by tag was not added."
  }
}

run "secure_defaults_are_applied" {
  command = plan

  assert {
    condition     = azurerm_storage_account.this.https_traffic_only_enabled == true
    error_message = "HTTPS-only must be enabled."
  }

  assert {
    condition     = azurerm_storage_account.this.min_tls_version == "TLS1_2"
    error_message = "Minimum TLS version must be TLS1_2."
  }

  assert {
    condition     = azurerm_storage_account.this.infrastructure_encryption_enabled == true
    error_message = "Infrastructure (double) encryption must be enabled."
  }

  assert {
    condition     = azurerm_storage_account.this.allow_nested_items_to_be_public == false
    error_message = "Public blob access must be disabled."
  }

  assert {
    condition     = azurerm_storage_account.this.shared_access_key_enabled == false
    error_message = "Shared access keys must be disabled by default."
  }

  assert {
    condition     = azurerm_storage_account.this.default_to_oauth_authentication == true
    error_message = "Entra ID (OAuth) must be the default authentication."
  }

  assert {
    condition     = azurerm_storage_account.this.cross_tenant_replication_enabled == false
    error_message = "Cross-tenant replication must be disabled."
  }

  assert {
    condition     = azurerm_storage_account.this.network_rules[0].default_action == "Deny"
    error_message = "Firewall must deny by default."
  }

  assert {
    condition     = azurerm_storage_account.this.account_replication_type == "ZRS"
    error_message = "Replication should default to ZRS."
  }
}

run "recovery_defaults_are_applied" {
  command = plan

  assert {
    condition     = azurerm_storage_account.this.blob_properties[0].versioning_enabled == true
    error_message = "Blob versioning must be enabled."
  }

  assert {
    condition     = azurerm_storage_account.this.blob_properties[0].delete_retention_policy[0].days == 7
    error_message = "Blob soft delete should default to 7 days."
  }

  assert {
    condition     = azurerm_storage_account.this.blob_properties[0].container_delete_retention_policy[0].days == 7
    error_message = "Container soft delete should default to 7 days."
  }
}

run "caller_tags_kept_but_managed_by_cannot_be_overridden" {
  command = plan

  variables {
    tags = { environment = "dev", managed_by = "portal" }
  }

  assert {
    condition     = azurerm_storage_account.this.tags["environment"] == "dev"
    error_message = "Caller tag was lost."
  }

  assert {
    condition     = azurerm_storage_account.this.tags["managed_by"] == "terraform"
    error_message = "managed_by must always be terraform."
  }
}

# ---------------------------------------------------------------------------
# name: 3-24 lowercase letters and digits
# ---------------------------------------------------------------------------

run "accepts_3_character_name" {
  command = plan

  variables {
    name = "st1"
  }
}

run "rejects_2_character_name" {
  command = plan

  variables {
    name = "st"
  }

  expect_failures = [var.name]
}

run "accepts_24_character_name" {
  command = plan

  variables {
    name = "st2345678901234567890123"
  }
}

run "rejects_25_character_name" {
  command = plan

  variables {
    name = "st23456789012345678901234"
  }

  expect_failures = [var.name]
}

run "rejects_name_with_dash" {
  command = plan

  variables {
    name = "st-test-dev"
  }

  expect_failures = [var.name]
}

run "rejects_name_with_uppercase" {
  command = plan

  variables {
    name = "stTestDev"
  }

  expect_failures = [var.name]
}

# ---------------------------------------------------------------------------
# Tier, replication and firewall choices
# ---------------------------------------------------------------------------

run "accepts_grs_replication" {
  command = plan

  variables {
    account_replication_type = "GRS"
  }
}

run "rejects_unknown_replication" {
  command = plan

  variables {
    account_replication_type = "XRS"
  }

  expect_failures = [var.account_replication_type]
}

run "rejects_unknown_tier" {
  command = plan

  variables {
    account_tier = "Basic"
  }

  expect_failures = [var.account_tier]
}

run "accepts_allow_default_action" {
  command = plan

  variables {
    network_default_action = "Allow"
  }

  assert {
    condition     = azurerm_storage_account.this.network_rules[0].default_action == "Allow"
    error_message = "network_default_action was not passed through."
  }
}

run "rejects_unknown_default_action" {
  command = plan

  variables {
    network_default_action = "Block"
  }

  expect_failures = [var.network_default_action]
}

run "shared_keys_can_be_enabled_deliberately" {
  command = plan

  variables {
    shared_access_key_enabled = true
  }

  assert {
    condition     = azurerm_storage_account.this.shared_access_key_enabled == true
    error_message = "shared_access_key_enabled was not passed through."
  }
}

# ---------------------------------------------------------------------------
# network_ip_rules
# ---------------------------------------------------------------------------

run "accepts_ip_and_cidr_rules" {
  command = plan

  variables {
    network_ip_rules = ["203.0.113.10", "198.51.100.0/24"]
  }

  assert {
    condition     = azurerm_storage_account.this.network_rules[0].ip_rules == toset(["203.0.113.10", "198.51.100.0/24"])
    error_message = "IP rules were not passed through."
  }
}

run "rejects_non_ip_rule" {
  command = plan

  variables {
    network_ip_rules = ["not-an-ip"]
  }

  expect_failures = [var.network_ip_rules]
}

run "rejects_slash_32_rule" {
  command = plan

  variables {
    network_ip_rules = ["203.0.113.10/32"]
  }

  expect_failures = [var.network_ip_rules]
}

run "rejects_octet_above_255" {
  command = plan

  variables {
    network_ip_rules = ["300.1.1.1"]
  }

  expect_failures = [var.network_ip_rules]
}

# ---------------------------------------------------------------------------
# Soft delete retention: 1-365 whole days
# ---------------------------------------------------------------------------

run "accepts_retention_limits" {
  command = plan

  variables {
    blob_soft_delete_retention_days      = 1
    container_soft_delete_retention_days = 365
  }
}

run "rejects_zero_blob_retention" {
  command = plan

  variables {
    blob_soft_delete_retention_days = 0
  }

  expect_failures = [var.blob_soft_delete_retention_days]
}

run "rejects_366_container_retention" {
  command = plan

  variables {
    container_soft_delete_retention_days = 366
  }

  expect_failures = [var.container_soft_delete_retention_days]
}

run "rejects_fractional_retention" {
  command = plan

  variables {
    blob_soft_delete_retention_days = 7.5
  }

  expect_failures = [var.blob_soft_delete_retention_days]
}

# ---------------------------------------------------------------------------
# Usual inputs
# ---------------------------------------------------------------------------

run "rejects_blank_resource_group" {
  command = plan

  variables {
    resource_group_name = " "
  }

  expect_failures = [var.resource_group_name]
}

run "rejects_display_name_location" {
  command = plan

  variables {
    location = "East US 2"
  }

  expect_failures = [var.location]
}
