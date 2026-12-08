# ---------------- Entorno de Container Apps ----------------
resource "azurerm_container_app_environment" "this" {
  name                           = "cae-${var.project_name}"
  resource_group_name            = var.resource_group_name
  location                       = var.location
  infrastructure_subnet_id       = var.aca_subnet_id
  internal_load_balancer_enabled = false 
  # Sirve para el entorno externo
  # Grupo de recursos que Azure gestiona para la infraestructura del entorno.
  infrastructure_resource_group_name = "rg-${var.project_name}-aca-infra"
  tags                               = var.tags

  # Perfil para escalar a cero
  workload_profile {
    name                  = "Consumption"
    workload_profile_type = "Consumption"
  }
}

# Registro del recurso compartido de Azure Files en el entorno
resource "azurerm_container_app_environment_storage" "data" {
  name                         = "tienda-data"
  container_app_environment_id = azurerm_container_app_environment.this.id
  account_name                 = var.storage_account_name
  share_name                   = var.share_name
  access_key                   = var.storage_account_key
  access_mode                  = "ReadWrite"
}

# ---------------- Aplicacion ----------------
resource "azurerm_container_app" "app" {
  name                         = "ca-${var.project_name}"
  container_app_environment_id = azurerm_container_app_environment.this.id
  resource_group_name          = var.resource_group_name
  revision_mode                = "Single"
  workload_profile_name        = "Consumption"
  tags                         = var.tags

  template {
    min_replicas = var.min_replicas
    max_replicas = var.max_replicas

    container {
      name   = "tienda-plus"
      image  = var.container_image
      cpu    = var.cpu
      memory = var.memory

      volume_mounts {
        name = "data"
        path = "/data"
      }
    }

    volume {
      name         = "data"
      storage_type = "AzureFile"
      storage_name = azurerm_container_app_environment_storage.data.name
    }
  }

  ingress {
    external_enabled = true
    target_port      = var.app_port
    transport        = "auto"

    traffic_weight {
      latest_revision = true
      percentage      = 100
    }
  }
}
