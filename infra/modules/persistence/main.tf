resource "random_string" "suffix" {
  length  = 6
  upper   = false
  special = false
}

resource "azurerm_storage_account" "data" {
  name                            = substr("st${replace(var.project_name, "-", "")}${random_string.suffix.result}", 0, 24)
  resource_group_name             = var.resource_group_name
  location                        = var.location
  account_tier                    = "Standard"
  account_replication_type        = "LRS"
  min_tls_version                 = "TLS1_2"
  allow_nested_items_to_be_public = false
  tags                            = var.tags
}

# Recurso compartido de Azure Files que se monta como volumen en el contenedor
resource "azurerm_storage_share" "data" {
  name               = "tienda-data"
  storage_account_id = azurerm_storage_account.data.id
  quota              = var.share_quota_gb
}
