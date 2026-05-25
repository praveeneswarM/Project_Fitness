resource "azurerm_monitor_autoscale_setting" "this" {
  name                = var.autoscale.name
  location            = var.autoscale.location
  resource_group_name = var.rg.name
  target_resource_id  = var.target_resource_id

  profile {
    name = "cpu-based"

    capacity {
      minimum = tostring(var.autoscale.min)
      default = tostring(var.autoscale.default)
      maximum = tostring(var.autoscale.max)
    }

    rule {
      metric_trigger {
        metric_name        = "Percentage CPU"
        metric_resource_id = var.target_resource_id
        time_grain         = var.autoscale.time_grain
        statistic          = "Average"
        time_window        = var.autoscale.time_window
        time_aggregation   = "Average"
        operator           = "GreaterThan"
        threshold          = var.autoscale.cpu_scale_out
      }

      scale_action {
        direction = "Increase"
        type      = "ChangeCount"
        value     = "1"
        cooldown  = var.autoscale.cooldown
      }
    }

    rule {
      metric_trigger {
        metric_name        = "Percentage CPU"
        metric_resource_id = var.target_resource_id
        time_grain         = var.autoscale.time_grain
        statistic          = "Average"
        time_window        = var.autoscale.time_window
        time_aggregation   = "Average"
        operator           = "LessThan"
        threshold          = var.autoscale.cpu_scale_in
      }

      scale_action {
        direction = "Decrease"
        type      = "ChangeCount"
        value     = "1"
        cooldown  = var.autoscale.cooldown
      }
    }
  }

  tags = try(var.rg.tags, {})
}

