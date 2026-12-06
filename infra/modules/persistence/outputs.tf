output "storage_account_name" { value = azurerm_storage_account.data.name }
output "share_name" { value = azurerm_storage_share.data.name }

output "storage_account_key" {
  value     = azurerm_storage_account.data.primary_access_key
  sensitive = true
}
