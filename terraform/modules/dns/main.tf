resource "azurerm_dns_zone" "this" {
  name                = var.dns.zone.name
  resource_group_name = var.rg.name
  tags                = try(var.rg.tags, {})
}

resource "azurerm_dns_a_record" "this" {
  for_each = var.dns.records

  name                = each.value.name
  zone_name           = azurerm_dns_zone.this.name
  resource_group_name = var.rg.name
  ttl                 = each.value.ttl
  records             = [var.public_ip_address]
  tags                = try(var.rg.tags, {})
}

