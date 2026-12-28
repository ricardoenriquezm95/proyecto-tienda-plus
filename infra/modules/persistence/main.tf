resource "random_string" "suffix" {
  length  = 6
  upper   = false
  special = false
}

# Patrón Database per Service: cada microservicio tiene su propio servidor, su propia
# base de datos y su propia contraseña. Ninguno puede entrar en los datos del otro.
locals {
  services = toset(["catalog", "orders"])
}

resource "azurerm_mssql_server" "this" {
  for_each = local.services

  name                         = "sql-${var.project_name}-${each.key}-${random_string.suffix.result}"
  resource_group_name          = var.resource_group_name
  location                     = var.location
  version                      = "12.0"
  administrator_login          = "tiendaadmin"
  administrator_login_password = var.db_passwords[each.key]
  minimum_tls_version          = "1.2"
  tags                         = var.tags
}

resource "azurerm_mssql_database" "this" {
  for_each = local.services

  name                 = "${each.key}_db"
  server_id            = azurerm_mssql_server.this[each.key].id
  sku_name             = "Basic"
  storage_account_type = "Local" # RGPD: las copias de seguridad se quedan en la región
  tags                 = var.tags
}

# 0.0.0.0 es el valor especial de Azure para "permitir servicios de Azure".
# No abre la base de datos al resto de Internet.
resource "azurerm_mssql_firewall_rule" "azure_services" {
  for_each = local.services

  name             = "allow-azure-services"
  server_id        = azurerm_mssql_server.this[each.key].id
  start_ip_address = "0.0.0.0"
  end_ip_address   = "0.0.0.0"
}
