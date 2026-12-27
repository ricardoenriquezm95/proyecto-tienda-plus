resource "random_string" "suffix" {
  length  = 6
  upper   = false
  special = false
}

resource "azurerm_mssql_server" "this" {
  name                         = "sql-${var.project_name}-${random_string.suffix.result}"
  resource_group_name          = var.resource_group_name
  location                     = var.location
  version                      = "12.0"
  administrator_login          = "tiendaadmin"
  administrator_login_password = var.db_password
  minimum_tls_version          = "1.2"
  tags                         = var.tags
}

# Una base de datos por microservicio
resource "azurerm_mssql_database" "this" {
  for_each = toset(["catalog_db", "orders_db"])

  name                 = each.key
  server_id            = azurerm_mssql_server.this.id
  sku_name             = "Basic"
  storage_account_type = "Local" # RGPD: las copias de seguridad se quedan en la región
  tags                 = var.tags
}

# 0.0.0.0 es el valor especial de Azure para "permitir servicios de Azure".
# No abre la base de datos al resto de Internet.
resource "azurerm_mssql_firewall_rule" "azure_services" {
  name             = "allow-azure-services"
  server_id        = azurerm_mssql_server.this.id
  start_ip_address = "0.0.0.0"
  end_ip_address   = "0.0.0.0"
}
