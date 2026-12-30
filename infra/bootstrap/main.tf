# -----------------------------------------------------------------------------
# BOOTSTRAP: crea el Storage Account que guardará el estado remoto de Terraform.
# Se ejecuta UNA sola vez (con estado local) antes que la infraestructura principal.
# El backend "azurerm" bloquea el estado automáticamente mediante "blob lease".
# -----------------------------------------------------------------------------
terraform {
  required_version = ">= 1.6.0"
  required_providers {
    azurerm = {
      source  = "hashicorp/azurerm"
      version = "~> 4.20"
    }
  }
}

# La suscripción se toma de la variable de entorno ARM_SUBSCRIPTION_ID
provider "azurerm" {
  features {}
}

variable "location" {
  type    = string
  default = "westeurope"
}

variable "state_storage_account_name" {
  description = "Nombre Unico para cada storage"
  type        = string
}

resource "azurerm_resource_group" "tfstate" {
  name     = "rg-tienda-plus-tfstate"
  location = var.location
}

resource "azurerm_storage_account" "tfstate" {
  name                            = var.state_storage_account_name
  resource_group_name             = azurerm_resource_group.tfstate.name
  location                        = azurerm_resource_group.tfstate.location
  account_tier                    = "Standard"
  account_replication_type        = "LRS"
  min_tls_version                 = "TLS1_2"
  allow_nested_items_to_be_public = false 

  # Uso de versionamiento por 7 dias
  blob_properties {
    versioning_enabled = true
    delete_retention_policy {
      days = 7
    }
  }

  # Evita borrar el estado por accidente
  lifecycle {
    prevent_destroy = true
  }
}

resource "azurerm_storage_container" "tfstate" {
  name                  = "tfstate"
  storage_account_id    = azurerm_storage_account.tfstate.id
  container_access_type = "private"
}

output "resource_group_name" {
  value = azurerm_resource_group.tfstate.name
}

output "storage_account_name" {
  value = azurerm_storage_account.tfstate.name
}

output "container_name" {
  value = azurerm_storage_container.tfstate.name
}
