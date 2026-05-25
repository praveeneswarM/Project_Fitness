output "private_dns_zone_ids" {
  value = [for z in azurerm_private_dns_zone.this : z.id]
}
