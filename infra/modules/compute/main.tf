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
