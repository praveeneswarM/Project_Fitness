terraform {
  required_version = ">= 1.6.0"

  required_providers {
    azurerm = {
      source  = "hashicorp/azurerm"
      version = ">= 4.0.0"
    }
    azapi = {
      source  = "azure/azapi"
      version = ">= 2.0.0"
    }
  }
}

provider "azurerm" {
  features {}
}

provider "azapi" {}

module "rg" {
  source = "./modules/resource_group"
  rg     = var.rg
}

module "hub_vnet" {
  source     = "./modules/networking"
  rg         = var.rg
  vnet       = var.hub_vnet
  depends_on = [module.rg]
}

module "app_vnet" {
  source     = "./modules/networking"
  rg         = var.rg
  vnet       = var.app_vnet
  depends_on = [module.rg]
}

module "data_vnet" {
  source     = "./modules/networking"
  rg         = var.rg
  vnet       = var.data_vnet
  depends_on = [module.rg]
}

locals {
  tags = try(var.rg.tags, {})

  peerings = {
    items = {
      hub_to_app = {
        name                         = "${var.hub_vnet.name}-to-${var.app_vnet.name}"
        source_resource_group_name   = var.rg.name
        source_virtual_network_name  = module.hub_vnet.vnet_name
        remote_vnet_id               = module.app_vnet.vnet_id
        allow_virtual_network_access = true
        allow_forwarded_traffic      = true
      }
      app_to_hub = {
        name                         = "${var.app_vnet.name}-to-${var.hub_vnet.name}"
        source_resource_group_name   = var.rg.name
        source_virtual_network_name  = module.app_vnet.vnet_name
        remote_vnet_id               = module.hub_vnet.vnet_id
        allow_virtual_network_access = true
        allow_forwarded_traffic      = true
      }
      hub_to_data = {
        name                         = "${var.hub_vnet.name}-to-${var.data_vnet.name}"
        source_resource_group_name   = var.rg.name
        source_virtual_network_name  = module.hub_vnet.vnet_name
        remote_vnet_id               = module.data_vnet.vnet_id
        allow_virtual_network_access = true
        allow_forwarded_traffic      = true
      }
      data_to_hub = {
        name                         = "${var.data_vnet.name}-to-${var.hub_vnet.name}"
        source_resource_group_name   = var.rg.name
        source_virtual_network_name  = module.data_vnet.vnet_name
        remote_vnet_id               = module.hub_vnet.vnet_id
        allow_virtual_network_access = true
        allow_forwarded_traffic      = true
      }
      app_to_data = {
        name                         = "${var.app_vnet.name}-to-${var.data_vnet.name}"
        source_resource_group_name   = var.rg.name
        source_virtual_network_name  = module.app_vnet.vnet_name
        remote_vnet_id               = module.data_vnet.vnet_id
        allow_virtual_network_access = true
        allow_forwarded_traffic      = true
      }
      data_to_app = {
        name                         = "${var.data_vnet.name}-to-${var.app_vnet.name}"
        source_resource_group_name   = var.rg.name
        source_virtual_network_name  = module.data_vnet.vnet_name
        remote_vnet_id               = module.app_vnet.vnet_id
        allow_virtual_network_access = true
        allow_forwarded_traffic      = true
      }
    }
  }

  nsgs = {
    items = {
      app_fitness = {
        name      = "${var.app_vnet.name}-fitness-nsg"
        location  = var.app_vnet.location
        tags      = local.tags
        subnet_id = module.app_vnet.subnet_ids["FitnessSubnet"]
        rules = [
          {
            name                       = "allow-http-from-appgw"
            priority                   = 100
            direction                  = "Inbound"
            access                     = "Allow"
            protocol                   = "Tcp"
            source_port_range          = "*"
            destination_port_range     = tostring(var.fitness_vmss.app_port)
            source_address_prefix      = var.hub_vnet.subnets["appgatewaysubnet"].address_prefix
            destination_address_prefix = "*"
          },
          {
            name                       = "allow-ssh-from-bastion"
            priority                   = 110
            direction                  = "Inbound"
            access                     = "Allow"
            protocol                   = "Tcp"
            source_port_range          = "*"
            destination_port_range     = "22"
            source_address_prefix      = var.hub_vnet.subnets["azurebastionsubnet"].address_prefix
            destination_address_prefix = "*"
          },
          {
            name                       = "allow-vnet-inbound"
            priority                   = 120
            direction                  = "Inbound"
            access                     = "Allow"
            protocol                   = "*"
            source_port_range          = "*"
            destination_port_range     = "*"
            source_address_prefix      = "VirtualNetwork"
            destination_address_prefix = "VirtualNetwork"
          },
          {
            name                       = "deny-internet-inbound"
            priority                   = 4096
            direction                  = "Inbound"
            access                     = "Deny"
            protocol                   = "*"
            source_port_range          = "*"
            destination_port_range     = "*"
            source_address_prefix      = "Internet"
            destination_address_prefix = "*"
          }
        ]
      }
      app_ghee = {
        name      = "${var.app_vnet.name}-ghee-nsg"
        location  = var.app_vnet.location
        tags      = local.tags
        subnet_id = module.app_vnet.subnet_ids["GheeSubnet"]
        rules = [
          {
            name                       = "allow-http-from-appgw"
            priority                   = 100
            direction                  = "Inbound"
            access                     = "Allow"
            protocol                   = "Tcp"
            source_port_range          = "*"
            destination_port_range     = tostring(var.ghee_vmss.app_port)
            source_address_prefix      = var.hub_vnet.subnets["appgatewaysubnet"].address_prefix
            destination_address_prefix = "*"
          },
          {
            name                       = "allow-ssh-from-bastion"
            priority                   = 110
            direction                  = "Inbound"
            access                     = "Allow"
            protocol                   = "Tcp"
            source_port_range          = "*"
            destination_port_range     = "22"
            source_address_prefix      = var.hub_vnet.subnets["azurebastionsubnet"].address_prefix
            destination_address_prefix = "*"
          },
          {
            name                       = "allow-vnet-inbound"
            priority                   = 120
            direction                  = "Inbound"
            access                     = "Allow"
            protocol                   = "*"
            source_port_range          = "*"
            destination_port_range     = "*"
            source_address_prefix      = "VirtualNetwork"
            destination_address_prefix = "VirtualNetwork"
          },
          {
            name                       = "deny-internet-inbound"
            priority                   = 4096
            direction                  = "Inbound"
            access                     = "Deny"
            protocol                   = "*"
            source_port_range          = "*"
            destination_port_range     = "*"
            source_address_prefix      = "Internet"
            destination_address_prefix = "*"
          }
        ]
      }
      data_private_endpoint = {
        name      = "${var.data_vnet.name}-pe-nsg"
        location  = var.data_vnet.location
        tags      = local.tags
        subnet_id = module.data_vnet.subnet_ids["PrivateEndpointSubnet"]
        rules = [
          {
            name                       = "allow-vnet-inbound"
            priority                   = 100
            direction                  = "Inbound"
            access                     = "Allow"
            protocol                   = "*"
            source_port_range          = "*"
            destination_port_range     = "*"
            source_address_prefix      = "VirtualNetwork"
            destination_address_prefix = "VirtualNetwork"
          }
        ]
      }
    }
  }
}

module "nsg" {
  source     = "./modules/nsg"
  rg         = var.rg
  nsg        = local.nsgs
  depends_on = [module.rg, module.hub_vnet, module.app_vnet, module.data_vnet]
}

module "appgw_public_ip" {
  source     = "./modules/public_ip"
  rg         = var.rg
  public_ip  = var.application_gateway.public_ip
  depends_on = [module.rg]
}

module "bastion_public_ip" {
  source     = "./modules/public_ip"
  rg         = var.rg
  public_ip  = var.hub_vnet.bastion.public_ip
  depends_on = [module.rg]
}

resource "azurerm_bastion_host" "hub" {
  name                = var.hub_vnet.bastion.name
  location            = var.hub_vnet.location
  resource_group_name = var.rg.name

  sku = "Standard"

  ip_configuration {
    name                 = "bastion-ipconfig"
    subnet_id            = module.hub_vnet.subnet_ids["AzureBastionSubnet"]
    public_ip_address_id = module.bastion_public_ip.public_ip_id
  }

  tags       = local.tags
  depends_on = [module.hub_vnet, module.bastion_public_ip]
}

module "cosmosdb" {
  source     = "./modules/cosmosdb"
  rg_id      = module.rg.id
  cluster    = var.data_vnet.cosmosdb
  depends_on = [module.rg]
}

module "private_dns" {
  source      = "./modules/private_dns"
  rg          = var.rg
  private_dns = var.data_vnet.private_dns
  vnet_links = {
    app  = module.app_vnet.vnet_id
    data = module.data_vnet.vnet_id
  }
  depends_on = [module.rg, module.app_vnet, module.data_vnet]
}

module "private_endpoint" {
  source               = "./modules/private_endpoint"
  rg                   = var.rg
  private_endpoint     = var.data_vnet.private_endpoint
  subnet_id            = module.data_vnet.subnet_ids["PrivateEndpointSubnet"]
  target_resource_id   = module.cosmosdb.mongo_cluster_id
  subresource_names    = ["mongoCluster"]
  private_dns_zone_ids = module.private_dns.private_dns_zone_ids
  depends_on           = [module.cosmosdb, module.private_dns, module.data_vnet]
}

module "peering" {
  source  = "./modules/peering"
  peering = local.peerings
  depends_on = [
    module.hub_vnet,
    module.app_vnet,
    module.data_vnet
  ]
}

module "application_gateway" {
  source              = "./modules/application_gateway"
  rg                  = var.rg
  application_gateway = var.application_gateway
  subnet_id           = module.hub_vnet.subnet_ids["AppGatewaySubnet"]
  public_ip_id        = module.appgw_public_ip.public_ip_id
  tags                = local.tags
  depends_on          = [module.rg, module.hub_vnet, module.appgw_public_ip]
}

resource "azurerm_lb" "fitness_ilb" {
  name                = "fitness-ilb"
  location            = var.app_vnet.location
  resource_group_name = var.rg.name
  sku                 = "Standard"

  frontend_ip_configuration {
    name                          = "fitness-fe"
    subnet_id                     = module.app_vnet.subnet_ids["FitnessSubnet"]
    private_ip_address_allocation = "Static"
    private_ip_address            = "10.1.1.10"
  }

  tags = local.tags
}

resource "azurerm_lb_backend_address_pool" "fitness" {
  name            = "fitness-bep"
  loadbalancer_id = azurerm_lb.fitness_ilb.id
}

resource "azurerm_lb_probe" "fitness" {
  name            = "fitness-probe"
  loadbalancer_id = azurerm_lb.fitness_ilb.id
  protocol        = "Tcp"
  port            = 80
}

resource "azurerm_lb_rule" "fitness" {
  name                           = "fitness-80"
  loadbalancer_id                = azurerm_lb.fitness_ilb.id
  protocol                       = "Tcp"
  frontend_port                  = 80
  backend_port                   = 80
  frontend_ip_configuration_name = "fitness-fe"
  backend_address_pool_ids       = [azurerm_lb_backend_address_pool.fitness.id]
  probe_id                       = azurerm_lb_probe.fitness.id
}

resource "azurerm_lb" "ghee_ilb" {
  name                = "ghee-ilb"
  location            = var.app_vnet.location
  resource_group_name = var.rg.name
  sku                 = "Standard"

  frontend_ip_configuration {
    name                          = "ghee-fe"
    subnet_id                     = module.app_vnet.subnet_ids["GheeSubnet"]
    private_ip_address_allocation = "Static"
    private_ip_address            = "10.1.2.10"
  }

  tags = local.tags
}

resource "azurerm_lb_backend_address_pool" "ghee" {
  name            = "ghee-bep"
  loadbalancer_id = azurerm_lb.ghee_ilb.id
}

resource "azurerm_lb_probe" "ghee" {
  name            = "ghee-probe"
  loadbalancer_id = azurerm_lb.ghee_ilb.id
  protocol        = "Tcp"
  port            = 80
}

resource "azurerm_lb_rule" "ghee" {
  name                           = "ghee-80"
  loadbalancer_id                = azurerm_lb.ghee_ilb.id
  protocol                       = "Tcp"
  frontend_port                  = 80
  backend_port                   = 80
  frontend_ip_configuration_name = "ghee-fe"
  backend_address_pool_ids       = [azurerm_lb_backend_address_pool.ghee.id]
  probe_id                       = azurerm_lb_probe.ghee.id
}

module "fitness_vmss" {
  source                                 = "./modules/vmss"
  rg                                     = var.rg
  vmss                                   = var.fitness_vmss
  admin_password                         = var.fitness_vmss.admin_password
  subnet_id                              = module.app_vnet.subnet_ids["FitnessSubnet"]
  nsg_id                                 = module.nsg.nsg_ids["app_fitness"]
  load_balancer_backend_address_pool_ids = [azurerm_lb_backend_address_pool.fitness.id]
  mongodb_uri                            = module.cosmosdb.mongodb_uri
  depends_on                             = [azurerm_lb_rule.fitness, module.nsg, module.private_endpoint]
}

module "ghee_vmss" {
  source                                 = "./modules/vmss"
  rg                                     = var.rg
  vmss                                   = var.ghee_vmss
  admin_password                         = var.ghee_vmss.admin_password
  subnet_id                              = module.app_vnet.subnet_ids["GheeSubnet"]
  nsg_id                                 = module.nsg.nsg_ids["app_ghee"]
  load_balancer_backend_address_pool_ids = [azurerm_lb_backend_address_pool.ghee.id]
  mongodb_uri                            = null
  depends_on                             = [azurerm_lb_rule.ghee, module.nsg]
}

module "autoscale_fitness" {
  source             = "./modules/autoscaling"
  rg                 = var.rg
  autoscale          = var.fitness_vmss.autoscale
  target_resource_id = module.fitness_vmss.vmss_id
  depends_on         = [module.fitness_vmss]
}

module "autoscale_ghee" {
  source             = "./modules/autoscaling"
  rg                 = var.rg
  autoscale          = var.ghee_vmss.autoscale
  target_resource_id = module.ghee_vmss.vmss_id
  depends_on         = [module.ghee_vmss]
}

module "dns" {
  source            = "./modules/dns"
  rg                = var.rg
  dns               = var.dns
  public_ip_address = module.appgw_public_ip.public_ip_address
  depends_on        = [module.application_gateway]
}
