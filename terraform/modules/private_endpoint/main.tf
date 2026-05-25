resource "azurerm_private_endpoint" "this" {
  name                = var.private_endpoint.name
  location            = var.private_endpoint.location
  resource_group_name = var.rg.name
  subnet_id           = var.subnet_id

  private_service_connection {
    name                           = "${var.private_endpoint.name}-psc"
    private_connection_resource_id = var.target_resource_id
    is_manual_connection           = false
    subresource_names              = var.subresource_names
  }

  private_dns_zone_group {
    name                 = "${var.private_endpoint.name}-pdzg"
    private_dns_zone_ids = var.private_dns_zone_ids
  }

  tags = try(var.rg.tags, {})
}

