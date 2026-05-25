locals {
  init_vars = {
    github_repo = var.vmss.github_repo
    app_port    = var.vmss.app_port
    mongodb_uri = var.mongodb_uri
    app_name    = var.vmss.name
  }
}

resource "azurerm_linux_virtual_machine_scale_set" "this" {
  name                = var.vmss.name
  location            = var.vmss.location
  resource_group_name = var.rg.name

  sku       = var.vmss.sku_name
  instances = var.vmss.autoscale.default

  upgrade_mode = "Automatic"

  admin_username = var.vmss.admin_username
  admin_password = var.admin_password

  disable_password_authentication = false

  source_image_reference {
    publisher = var.vmss.source_image_reference.publisher
    offer     = var.vmss.source_image_reference.offer
    sku       = var.vmss.source_image_reference.sku
    version   = var.vmss.source_image_reference.version
  }

  os_disk {
    storage_account_type = "Standard_LRS"
    caching              = "ReadWrite"
  }

  network_interface {
    name                      = "${var.vmss.name}-nic"
    primary                   = true
    network_security_group_id = var.nsg_id

    ip_configuration {
      name      = "ipconfig"
      primary   = true
      subnet_id = var.subnet_id

      load_balancer_backend_address_pool_ids = var.load_balancer_backend_address_pool_ids
    }
  }

  custom_data = base64encode(templatefile("${path.root}/scripts/${var.vmss.init_script}", local.init_vars))

  tags = try(var.rg.tags, {})
}
