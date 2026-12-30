output "vnet_id" { value = azurerm_virtual_network.this.id }

output "aca_subnet_id" {
  value = azurerm_subnet.aca.id
  depends_on = [
    azurerm_subnet_network_security_group_association.aca,
    azurerm_subnet_route_table_association.aca,
  ]
}

output "private_subnet_id" { value = azurerm_subnet.private.id }
output "aca_nsg_id" { value = azurerm_network_security_group.aca.id }
