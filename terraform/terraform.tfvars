rg = {
  name     = "fitness-rg"
  location = "west us 2"
  tags = {
    project = "multi-application-azure-infrastructure"
    owner   = "platform"
    env     = "prod"
  }
}

hub_vnet = {
  name          = "hub-vnet"
  location      = "central india"
  address_space = ["10.0.0.0/16"]
  subnets = {
    azurebastionsubnet = {
      name           = "AzureBastionSubnet"
      address_prefix = "10.0.1.0/24"
    }
    appgatewaysubnet = {
      name           = "AppGatewaySubnet"
      address_prefix = "10.0.0.0/24"
    }
  }

  bastion = {
    name = "hub-bastion"
    public_ip = {
      name              = "hub-bastion-pip"
      location          = "central india"
      allocation_method = "Static"
      sku               = "Standard"
    }
  }
}

app_vnet = {
  name          = "app-vnet"
  location      = "central india"
  address_space = ["10.1.0.0/16"]
  subnets = {
    fitnesssubnet = {
      name           = "FitnessSubnet"
      address_prefix = "10.1.1.0/24"
    }
    gheesubnet = {
      name           = "GheeSubnet"
      address_prefix = "10.1.2.0/24"
    }
  }
}

data_vnet = {
  name          = "data-vnet"
  location      = "central india"
  address_space = ["10.2.0.0/16"]
  subnets = {
    privateendpointsubnet = {
      name           = "PrivateEndpointSubnet"
      address_prefix = "10.2.0.0/24"
    }
  }

  cosmosdb = {
    name                  = "fitness-mongo"
    location              = "central india"
    server_version        = "7.0"
    public_network_access = "Disabled"
    administrator = {
      username = "mongoadmin"
      password = "Praveen@12345"
    }
    node_group = {
      sku          = "M30"
      node_count   = 3
      disk_size_gb = 128
      enable_ha    = true
    }
    dns_suffix = "mongocluster.cosmos.azure.com"
  }

  private_endpoint = {
    name     = "mongo-pe"
    location = "central india"
  }

  private_dns = {
    zones = [
      "privatelink.mongo.cosmos.azure.com",
      "privatelink.mongocluster.cosmos.azure.com"
    ]
  }
}

application_gateway = {
  name     = "hub-appgw"
  location = "central india"

  waf = {
    enabled = true
    mode    = "Prevention"
  }

  autoscale = {
    min_capacity = 2
    max_capacity = 10
  }

  public_ip = {
    name              = "hub-appgw-pip"
    location          = "central india"
    allocation_method = "Static"
    sku               = "Standard"
  }

  sites = {
    fitness = {
      host_name          = "fitness.printnow.space"
      backend_port       = 80
      probe_path         = "/"
      backend_ip_address = "10.1.1.10"
    }
    organic = {
      host_name          = "organic.printnow.space"
      backend_port       = 80
      probe_path         = "/"
      backend_ip_address = "10.1.2.10"
    }
  }
}

fitness_vmss = {
  name           = "fitness-vmss"
  location       = "central india"
  sku_name       = "Standard_F1s"
  app_port       = 5000
  init_script    = "fitness-init.sh"
  admin_username = "azureuser"
  admin_password = "Praveen@123"

  source_image_reference = {
    publisher = "Canonical"
    offer     = "0001-com-ubuntu-server-jammy"
    sku       = "22_04-lts-gen2"
    version   = "latest"
  }

  github_repo = "https://github.com/Suryaa11/Fitness_Tracker.git"

  autoscale = {
    name          = "fitness-autoscale"
    location      = "central india"
    min           = 1
    default       = 1
    max           = 2
    cpu_scale_out = 20
    cpu_scale_in  = 10
    cooldown      = "PT5M"
    time_grain    = "PT1M"
    time_window   = "PT5M"
  }
}

ghee_vmss = {
  name           = "ghee-vmss"
  location       = "central india"
  sku_name       = "Standard_F1s"
  app_port       = 3000
  init_script    = "ghee-init.sh"
  admin_username = "azureuser"
  admin_password = "Praveen@123"

  source_image_reference = {
    publisher = "Canonical"
    offer     = "0001-com-ubuntu-server-jammy"
    sku       = "22_04-lts-gen2"
    version   = "latest"
  }

  github_repo = "https://github.com/msocial123/Organic-Ghee"

  autoscale = {
    name          = "ghee-autoscale"
    location      = "central india"
    min           = 1
    default       = 1
    max           = 2
    cpu_scale_out = 20
    cpu_scale_in  = 10
    cooldown      = "PT5M"
    time_grain    = "PT1M"
    time_window   = "PT5M"
  }
}

dns = {
  zone = {
    name = "printnow.space"
  }
  records = {
    fitness = {
      name = "fitness"
      ttl  = 300
    }
    organic = {
      name = "organic"
      ttl  = 300
    }
  }
}
