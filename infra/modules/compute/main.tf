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

# ---------------- Microservicios (solo accesibles dentro del entorno) ----------------
locals {
  # El nombre de cada app es su nombre DNS interno: coincide con services/gateway/nginx.conf
  services = {
    "catalog-service" = {
      port = 8000
      db   = "catalog"
      env  = { ROOT_PATH = "/catalog", SEED_DEMO_DATA = "true" }
    }
    "orders-service" = {
      port = 8001
      db   = "orders"
      env  = { ROOT_PATH = "/orders", CATALOG_SERVICE_URL = "http://catalog-service:8000" }
    }
  }
}

resource "azurerm_container_app" "service" {
  for_each = local.services

  name                         = each.key
  container_app_environment_id = azurerm_container_app_environment.this.id
  resource_group_name          = var.resource_group_name
  revision_mode                = "Single"
  workload_profile_name        = "Consumption"
  tags                         = var.tags

  secret {
    name  = "db-password"
    value = var.db_passwords[each.value.db]
  }
  secret {
    name  = "admin-token"
    value = var.admin_token
  }
  secret {
    name  = "internal-api-token"
    value = var.internal_api_token
  }

  template {
    min_replicas = var.min_replicas
    max_replicas = var.max_replicas

    container {
      name   = each.key
      image  = "${var.image_registry}/tienda-plus-${each.key}:${var.image_tag}"
      cpu    = var.cpu
      memory = var.memory

      env {
        name  = "DB_HOST"
        value = var.databases[each.value.db].host
      }
      env {
        name  = "DB_USER"
        value = var.databases[each.value.db].user
      }
      env {
        name  = "DB_NAME"
        value = var.databases[each.value.db].name
      }
      env {
        name        = "DB_PASSWORD"
        secret_name = "db-password"
      }
      env {
        name        = "ADMIN_TOKEN"
        secret_name = "admin-token"
      }
      env {
        name        = "INTERNAL_API_TOKEN"
        secret_name = "internal-api-token"
      }
      dynamic "env" {
        for_each = each.value.env
        content {
          name  = env.key
          value = env.value
        }
      }

      # Rolling Update: la revisión nueva no recibe tráfico hasta superar esta sonda
      readiness_probe {
        transport = "HTTP"
        port      = each.value.port
        path      = "/health/live"
      }
    }
  }

  ingress {
    external_enabled = false
    transport        = "tcp"
    target_port      = each.value.port
    exposed_port     = each.value.port

    traffic_weight {
      latest_revision = true
      percentage      = 100
    }
  }

  # La versión de la imagen la gestiona cd.yml. Sin esto, cada despliegue parecería drift.
  lifecycle {
    ignore_changes = [template[0].container[0].image]
  }
}

# ---------------- API Gateway (única app pública) ----------------
resource "azurerm_container_app" "gateway" {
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
      name   = "gateway"
      image  = "${var.image_registry}/tienda-plus-gateway:${var.image_tag}"
      cpu    = var.cpu
      memory = var.memory

      readiness_probe {
        transport = "HTTP"
        port      = 8080
        path      = "/healthz"
      }
    }
  }

  ingress {
    external_enabled = true
    target_port      = 8080
    transport        = "auto"

    traffic_weight {
      latest_revision = true
      percentage      = 100
    }
  }

  lifecycle {
    ignore_changes = [template[0].container[0].image]
  }

  # Nginx necesita que los microservicios existan al arrancar
  depends_on = [azurerm_container_app.service]
}
