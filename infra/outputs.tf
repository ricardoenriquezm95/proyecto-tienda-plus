output "resource_group" {
  value = azurerm_resource_group.main.name
}

output "vnet_id" {
  value = module.network.vnet_id
}

output "aca_subnet_id" {
  value = module.network.aca_subnet_id
}

output "private_subnet_id" {
  value = module.network.private_subnet_id
}

output "container_app_environment_id" {
  value = module.compute.environment_id
}

output "container_app_name" {
  value = module.compute.app_name
}

output "app_url" {
  value = module.compute.app_url
}

output "db_host" {
  value = module.persistence.db_host
}

output "azure_client_id" {
  value = module.identity.client_id
}
