resource "azurerm_virtual_network" "this" {
  name                = var.vnet.name
  location            = var.vnet.location
  resource_group_name = var.rg.name
  address_space       = var.vnet.address_space
  tags                = try(var.rg.tags, {})
}

resource "azurerm_subnet" "this" {
  for_each = var.vnet.subnets

  name                 = each.value.name
  resource_group_name  = var.rg.name
  virtual_network_name = azurerm_virtual_network.this.name
  address_prefixes     = [each.value.address_prefix]
}

