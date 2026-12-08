
locals {
  tags = {
    project   = var.project_name
    managedBy = "terraform"
    hito      = "3"
  }
}

resource "azurerm_resource_group" "main" {
  name     = "rg-${var.project_name}"
  location = var.location
  tags     = local.tags
}

module "network" {
  source = "./modules/network"

  project_name        = var.project_name
  resource_group_name = azurerm_resource_group.main.name
  location            = azurerm_resource_group.main.location
  vnet_cidr           = var.vnet_cidr
  aca_subnet_cidr     = var.aca_subnet_cidr
  private_subnet_cidr = var.private_subnet_cidr
  allowed_ingress     = var.allowed_ingress
  tags                = local.tags
}

module "persistence" {
  source = "./modules/persistence"

  project_name        = var.project_name
  resource_group_name = azurerm_resource_group.main.name
  location            = azurerm_resource_group.main.location
  share_quota_gb      = var.share_quota_gb
  tags                = local.tags
}

module "compute" {
  source = "./modules/compute"

  project_name         = var.project_name
  resource_group_name  = azurerm_resource_group.main.name
  location             = azurerm_resource_group.main.location
  aca_subnet_id        = module.network.aca_subnet_id
  container_image      = var.container_image
  app_port             = var.app_port
  cpu                  = var.cpu
  memory               = var.memory
  min_replicas         = var.min_replicas
  max_replicas         = var.max_replicas
  storage_account_name = module.persistence.storage_account_name
  storage_account_key  = module.persistence.storage_account_key
  share_name           = module.persistence.share_name
  tags                 = local.tags
}
