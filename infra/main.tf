locals {
  tags = {
    project   = var.project_name
    managedBy = "terraform"
    hito      = "4"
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
  location            = var.sql_location
  db_password         = var.db_password
  tags                = local.tags
}

module "compute" {
  source = "./modules/compute"

  project_name        = var.project_name
  resource_group_name = azurerm_resource_group.main.name
  location            = azurerm_resource_group.main.location
  aca_subnet_id       = module.network.aca_subnet_id
  container_image     = var.container_image
  app_port            = var.app_port
  cpu                 = var.cpu
  memory              = var.memory
  min_replicas        = var.min_replicas
  max_replicas        = var.max_replicas
  tags                = local.tags
}
