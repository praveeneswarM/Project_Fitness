resource "azurerm_network_security_group" "this" {
  for_each = var.nsg.items

  name                = each.value.name
  location            = each.value.location
  resource_group_name = var.rg.name
  tags                = try(each.value.tags, {})
}

locals {
  rules = flatten([
    for nsg_key, nsg_value in var.nsg.items : [
      for rule in try(nsg_value.rules, []) : merge(rule, { nsg_key = nsg_key })
    ]
  ])
}

resource "azurerm_network_security_rule" "this" {
  for_each = { for r in local.rules : "${r.nsg_key}-${r.name}" => r }

  name                        = each.value.name
  priority                    = each.value.priority
  direction                   = each.value.direction
  access                      = each.value.access
  protocol                    = each.value.protocol
  source_port_range           = each.value.source_port_range
  destination_port_range      = each.value.destination_port_range
  source_address_prefix       = each.value.source_address_prefix
  destination_address_prefix  = each.value.destination_address_prefix
  resource_group_name         = var.rg.name
  network_security_group_name = azurerm_network_security_group.this[each.value.nsg_key].name
}

resource "azurerm_subnet_network_security_group_association" "this" {
  for_each = var.nsg.items

  subnet_id                 = each.value.subnet_id
  network_security_group_id = azurerm_network_security_group.this[each.key].id
}
