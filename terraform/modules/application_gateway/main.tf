locals {
  frontend_ip_configuration_name = "public-frontend"
  frontend_port_name             = "http-80"
  gateway_ip_configuration_name  = "appgw-ipcfg"

  backend_pools = {
    for site_key, site in var.application_gateway.sites :
    site_key => {
      name      = "${site_key}-bep"
      host_name = site.host_name
      port      = site.backend_port
      path      = site.probe_path
      ip        = site.backend_ip_address
    }
  }
}

resource "azurerm_application_gateway" "this" {
  name                = var.application_gateway.name
  location            = var.application_gateway.location
  resource_group_name = var.rg.name

  firewall_policy_id = azurerm_web_application_firewall_policy.this.id

  sku {
    name = "WAF_v2"
    tier = "WAF_v2"
  }

  autoscale_configuration {
    min_capacity = var.application_gateway.autoscale.min_capacity
    max_capacity = var.application_gateway.autoscale.max_capacity
  }

  gateway_ip_configuration {
    name      = local.gateway_ip_configuration_name
    subnet_id = var.subnet_id
  }

  frontend_port {
    name = local.frontend_port_name
    port = 80
  }

  frontend_ip_configuration {
    name                 = local.frontend_ip_configuration_name
    public_ip_address_id = var.public_ip_id
  }

  dynamic "backend_address_pool" {
    for_each = local.backend_pools
    content {
      name         = backend_address_pool.value.name
      ip_addresses = [backend_address_pool.value.ip]
    }
  }

  dynamic "probe" {
    for_each = local.backend_pools
    content {
      name                                      = "${probe.key}-probe"
      protocol                                  = "Http"
      path                                      = probe.value.path
      interval                                  = 30
      timeout                                   = 30
      unhealthy_threshold                       = 3
      pick_host_name_from_backend_http_settings = true
      match {
        status_code = ["200-399"]
      }
    }
  }

  dynamic "backend_http_settings" {
    for_each = local.backend_pools
    content {
      name                  = "${backend_http_settings.key}-bhs"
      cookie_based_affinity = "Disabled"
      port                  = backend_http_settings.value.port
      protocol              = "Http"
      request_timeout       = 60

      host_name = backend_http_settings.value.host_name

      probe_name = "${backend_http_settings.key}-probe"
    }
  }

  dynamic "http_listener" {
    for_each = local.backend_pools
    content {
      name                           = "${http_listener.key}-listener"
      frontend_ip_configuration_name = local.frontend_ip_configuration_name
      frontend_port_name             = local.frontend_port_name
      protocol                       = "Http"
      host_name                      = http_listener.value.host_name
    }
  }

  dynamic "request_routing_rule" {
    for_each = local.backend_pools
    content {
      name                       = "${request_routing_rule.key}-rule"
      rule_type                  = "Basic"
      http_listener_name         = "${request_routing_rule.key}-listener"
      backend_address_pool_name  = request_routing_rule.value.name
      backend_http_settings_name = "${request_routing_rule.key}-bhs"
      priority                   = 100 + index(keys(local.backend_pools), request_routing_rule.key)
    }
  }

  tags = var.tags
}

resource "azurerm_web_application_firewall_policy" "this" {
  name                = "${var.application_gateway.name}-waf-policy-${replace(var.application_gateway.location, " ", "")}"
  location            = var.application_gateway.location
  resource_group_name = var.rg.name

  policy_settings {
    enabled                     = var.application_gateway.waf.enabled
    mode                        = var.application_gateway.waf.mode
    request_body_check          = true
    max_request_body_size_in_kb = 128
    file_upload_limit_in_mb     = 100
  }

  managed_rules {
    managed_rule_set {
      type    = "OWASP"
      version = "3.2"
    }
  }

  tags = var.tags
}
