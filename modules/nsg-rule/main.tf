# Azure has a single field (e.g. destination_port_range) and a list field
# (destination_port_ranges) for ports and for addresses. "*" and service tags
# such as Internet are only accepted in the single field.
#
# This module takes one list per setting and picks the field itself:
#   1 entry   -> single field (list field left out)
#   2 or more -> list field   (single field left out)
# null means "leave this field out", so exactly one of each pair is ever sent.
locals {
  single_source_port      = length(var.source_port_ranges) == 1
  single_destination_port = length(var.destination_port_ranges) == 1
  single_source_address   = length(var.source_address_prefixes) == 1
  single_destination_addr = length(var.destination_address_prefixes) == 1
}

resource "azurerm_network_security_rule" "this" {
  name                        = var.name
  resource_group_name         = var.resource_group_name
  network_security_group_name = var.network_security_group_name
  priority                    = var.priority
  direction                   = var.direction
  access                      = var.access
  protocol                    = var.protocol
  description                 = var.description

  source_port_range  = local.single_source_port ? var.source_port_ranges[0] : null
  source_port_ranges = local.single_source_port ? null : var.source_port_ranges

  destination_port_range  = local.single_destination_port ? var.destination_port_ranges[0] : null
  destination_port_ranges = local.single_destination_port ? null : var.destination_port_ranges

  source_address_prefix   = local.single_source_address ? var.source_address_prefixes[0] : null
  source_address_prefixes = local.single_source_address ? null : var.source_address_prefixes

  destination_address_prefix   = local.single_destination_addr ? var.destination_address_prefixes[0] : null
  destination_address_prefixes = local.single_destination_addr ? null : var.destination_address_prefixes
}
