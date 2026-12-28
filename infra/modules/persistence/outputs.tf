# Datos de conexión de cada microservicio (sin contraseñas)
output "databases" {
  value = {
    for key, server in azurerm_mssql_server.this : key => {
      host = server.fully_qualified_domain_name
      user = "${server.administrator_login}@${server.name}"
      name = azurerm_mssql_database.this[key].name
    }
  }

  # Las apps no se crean hasta que las bases de datos estén listas
  depends_on = [azurerm_mssql_firewall_rule.azure_services]
}
