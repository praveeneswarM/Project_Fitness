resource "azurerm_private_dns_zone" "this" {
  for_each = toset(var.private_dns.zones)

  name                = each.value
  resource_group_name = var.rg.name
  tags                = try(var.rg.tags, {})
}

locals {
  links = flatten([
    for zone_name, zone in azurerm_private_dns_zone.this : [
      for link_key, vnet_id in var.vnet_links : {
        zone_name = zone_name
        link_key  = link_key
        vnet_id   = vnet_id
      }
    ]
  ])
}

resource "azurerm_private_dns_zone_virtual_network_link" "this" {
  for_each = { for l in local.links : "${l.zone_name}-${l.link_key}" => l }

  name                  = "${each.value.link_key}-link"
  resource_group_name   = var.rg.name
  private_dns_zone_name = azurerm_private_dns_zone.this[each.value.zone_name].name
  virtual_network_id    = each.value.vnet_id

  registration_enabled = false
  tags                 = try(var.rg.tags, {})
}

