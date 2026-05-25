resource "azurerm_public_ip" "this" {
  name                = var.public_ip.name
  location            = var.public_ip.location
  resource_group_name = var.rg.name

  allocation_method = var.public_ip.allocation_method
  sku               = var.public_ip.sku

  tags = try(var.rg.tags, {})
}

