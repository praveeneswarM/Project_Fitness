terraform {
  required_providers {
    azapi = {
      source = "azure/azapi"
    }
  }
}

resource "azapi_resource" "mongo_cluster" {
  type      = "Microsoft.DocumentDB/mongoClusters@2024-06-01-preview"
  name      = var.cluster.name
  parent_id = var.rg_id
  location  = var.cluster.location
  tags      = try(var.cluster.tags, {})

  body = {
    properties = {
      administratorLogin         = var.cluster.administrator.username
      administratorLoginPassword = var.cluster.administrator.password
      createMode                 = "Default"
      serverVersion              = var.cluster.server_version
      publicNetworkAccess        = var.cluster.public_network_access
      nodeGroupSpecs = [
        {
          kind       = "Shard"
          sku        = var.cluster.node_group.sku
          nodeCount  = var.cluster.node_group.node_count
          diskSizeGB = var.cluster.node_group.disk_size_gb
          enableHa   = var.cluster.node_group.enable_ha
        }
      ]
    }
  }
}

locals {
  mongo_host  = "${var.cluster.name}.${var.cluster.dns_suffix}"
  mongodb_uri = "mongodb+srv://${var.cluster.administrator.username}:${urlencode(var.cluster.administrator.password)}@${local.mongo_host}/?tls=true&retryWrites=false"
}
