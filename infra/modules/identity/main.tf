# Identidad de GitHub Actions. Usa OIDC: no hay ninguna contraseña de Azure que guardar.
resource "azurerm_user_assigned_identity" "github" {
  name                = "id-${var.project_name}-github"
  resource_group_name = var.resource_group_name
  location            = var.location
  tags                = var.tags
}

# Solo se admiten workflows de la rama main de este repositorio
resource "azurerm_federated_identity_credential" "github" {
  name                      = "github-main"
  user_assigned_identity_id = azurerm_user_assigned_identity.github.id
  issuer                    = "https://token.actions.githubusercontent.com"
  audience                  = ["api://AzureADTokenExchange"]
  subject                   = "${var.github_oidc_prefix}:ref:refs/heads/main"
}

# ---------------- Mínimo privilegio ----------------
# 1. Leer la infraestructura (terraform plan)
resource "azurerm_role_assignment" "reader" {
  scope                = var.resource_group_id
  role_definition_name = "Reader"
  principal_id         = azurerm_user_assigned_identity.github.principal_id
  principal_type       = "ServicePrincipal"
}

# 2. Actualizar las Container Apps, y nada más
resource "azurerm_role_definition" "deploy" {
  name              = "${var.project_name}-deploy"
  scope             = var.resource_group_id
  assignable_scopes = [var.resource_group_id]

  permissions {
    actions = [
      "Microsoft.App/containerApps/write",
      "Microsoft.App/containerApps/listSecrets/action",
      "Microsoft.App/managedEnvironments/join/action",
    ]
  }
}

resource "azurerm_role_assignment" "deploy" {
  scope              = var.resource_group_id
  role_definition_id = azurerm_role_definition.deploy.role_definition_resource_id
  principal_id       = azurerm_user_assigned_identity.github.principal_id
  principal_type     = "ServicePrincipal"
}

# 3. Leer el estado remoto de Terraform, sin poder modificarlo
resource "azurerm_role_assignment" "tfstate" {
  for_each = toset(["Reader", "Storage Blob Data Reader"])

  scope                = var.tfstate_storage_account_id
  role_definition_name = each.key
  principal_id         = azurerm_user_assigned_identity.github.principal_id
  principal_type       = "ServicePrincipal"
}
