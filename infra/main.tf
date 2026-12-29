locals {
  tags = {
    project   = var.project_name
    managedBy = "terraform"
    hito      = "4"
  }

  # Una contraseña distinta para la base de datos de cada microservicio
  db_passwords = {
    catalog = var.catalog_db_password
    orders  = var.orders_db_password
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
  db_passwords        = local.db_passwords
  tags                = local.tags
}

module "compute" {
  source = "./modules/compute"

  project_name        = var.project_name
  resource_group_name = azurerm_resource_group.main.name
  location            = azurerm_resource_group.main.location
  aca_subnet_id       = module.network.aca_subnet_id
  image_registry      = var.image_registry
  image_tag           = var.image_tag
  databases           = module.persistence.databases
  db_passwords        = local.db_passwords
  admin_token         = var.admin_token
  internal_api_token  = var.internal_api_token
  cpu                 = var.cpu
  memory              = var.memory
  min_replicas        = var.min_replicas
  max_replicas        = var.max_replicas
  tags                = local.tags
}

module "identity" {
  source = "./modules/identity"

  project_name               = var.project_name
  resource_group_name        = azurerm_resource_group.main.name
  resource_group_id          = azurerm_resource_group.main.id
  location                   = azurerm_resource_group.main.location
  github_oidc_prefix         = var.github_oidc_prefix
  tfstate_storage_account_id = var.tfstate_storage_account_id
  tags                       = local.tags
}
