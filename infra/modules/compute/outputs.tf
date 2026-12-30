output "environment_id" { value = azurerm_container_app_environment.this.id }
output "app_name" { value = azurerm_container_app.gateway.name }
output "app_url" { value = "https://${azurerm_container_app.gateway.ingress[0].fqdn}" }
