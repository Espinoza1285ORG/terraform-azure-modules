terraform {
  # 1.9+ lets validation rules reference other variables. This module needs it:
  # next_hop_in_ip_address is checked against next_hop_type.
  required_version = ">= 1.9"

  required_providers {
    azurerm = {
      source = "hashicorp/azurerm"
      # Any 4.x release, never 5.0. A module allows a range; the exact
      # version is locked by the caller (Terragrunt + .terraform.lock.hcl).
      version = "~> 4.0"
    }
  }

  # No provider "azurerm" {} block here on purpose: the caller supplies the
  # subscription and login settings, which keeps this module environment-neutral.
}
