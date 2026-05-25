output "mongo_cluster_id" {
  value = azapi_resource.mongo_cluster.id
}

output "mongodb_uri" {
  value     = local.mongodb_uri
  sensitive = true
}
