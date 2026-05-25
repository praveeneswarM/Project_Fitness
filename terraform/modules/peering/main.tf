locals {
  peerings = var.peering.items

  phase1 = {
    for k, v in local.peerings : k => v
    if contains(["hub_to_app", "app_to_hub"], k)
  }

  phase2 = {
    for k, v in local.peerings : k => v
    if contains(["hub_to_data", "data_to_hub"], k)
  }

  phase3 = {
    for k, v in local.peerings : k => v
    if contains(["app_to_data", "data_to_app"], k)
  }
}

moved {
  from = azurerm_virtual_network_peering.this["hub_to_app"]
  to   = azurerm_virtual_network_peering.phase1["hub_to_app"]
}

moved {
  from = azurerm_virtual_network_peering.this["app_to_hub"]
  to   = azurerm_virtual_network_peering.phase1["app_to_hub"]
}

moved {
  from = azurerm_virtual_network_peering.this["hub_to_data"]
  to   = azurerm_virtual_network_peering.phase2["hub_to_data"]
}

moved {
  from = azurerm_virtual_network_peering.this["data_to_hub"]
  to   = azurerm_virtual_network_peering.phase2["data_to_hub"]
}

moved {
  from = azurerm_virtual_network_peering.this["app_to_data"]
  to   = azurerm_virtual_network_peering.phase3["app_to_data"]
}

moved {
  from = azurerm_virtual_network_peering.this["data_to_app"]
  to   = azurerm_virtual_network_peering.phase3["data_to_app"]
}

resource "azurerm_virtual_network_peering" "phase1" {
  for_each = local.phase1

  name                      = each.value.name
  resource_group_name       = each.value.source_resource_group_name
  virtual_network_name      = each.value.source_virtual_network_name
  remote_virtual_network_id = each.value.remote_vnet_id

  allow_virtual_network_access = each.value.allow_virtual_network_access
  allow_forwarded_traffic      = each.value.allow_forwarded_traffic

  timeouts {
    create = "60m"
    update = "60m"
  }
}

resource "azurerm_virtual_network_peering" "phase2" {
  for_each = local.phase2

  name                      = each.value.name
  resource_group_name       = each.value.source_resource_group_name
  virtual_network_name      = each.value.source_virtual_network_name
  remote_virtual_network_id = each.value.remote_vnet_id

  allow_virtual_network_access = each.value.allow_virtual_network_access
  allow_forwarded_traffic      = each.value.allow_forwarded_traffic

  depends_on = [azurerm_virtual_network_peering.phase1]

  timeouts {
    create = "60m"
    update = "60m"
  }
}

resource "azurerm_virtual_network_peering" "phase3" {
  for_each = local.phase3

  name                      = each.value.name
  resource_group_name       = each.value.source_resource_group_name
  virtual_network_name      = each.value.source_virtual_network_name
  remote_virtual_network_id = each.value.remote_vnet_id

  allow_virtual_network_access = each.value.allow_virtual_network_access
  allow_forwarded_traffic      = each.value.allow_forwarded_traffic

  depends_on = [azurerm_virtual_network_peering.phase2]

  timeouts {
    create = "60m"
    update = "60m"
  }
}
