output "db_host" {
  value = azurerm_mssql_server.this.fully_qualified_domain_name

  # Las apps no se crean hasta que las bases de datos estén listas
  depends_on = [azurerm_mssql_database.this, azurerm_mssql_firewall_rule.azure_services]
}

output "db_user" { value = "${azurerm_mssql_server.this.administrator_login}@${azurerm_mssql_server.this.name}" }
