data "azurerm_client_config" "current" {}
locals {
  tags = {
    Project   = "TradeOps360"
    ManagedBy = "Terraform"
    Purpose   = "SyntheticPortfolioLab"
  }
  principals = merge(
    { for env in var.environments : "plan-${env}" => { env = env, role = "plan" } },
    { for env in var.environments : "infra-${env}" => { env = env, role = "infra" } },
    { for env in var.environments : "deploy-${env}" => { env = env, role = "deploy" } },
    { "release" = { env = "shared", role = "release" } }
  )
}
module "shared" {
  source   = "../modules/resource-group"
  name     = "rg-tradeops-shared"
  location = var.location
  tags     = local.tags
}
module "environment" {
  for_each = var.environments
  source   = "../modules/resource-group"
  name     = "rg-tradeops-${each.key}"
  location = var.location
  tags     = merge(local.tags, { Environment = each.key })
}
module "acr" {
  source              = "../modules/acr"
  name                = var.acr_name
  resource_group_name = module.shared.name
  location            = var.location
  tags                = local.tags
}
resource "azurerm_storage_account" "state" {
  name                            = var.state_account_name
  resource_group_name             = module.shared.name
  location                        = var.location
  account_tier                    = "Standard"
  account_replication_type        = "LRS"
  min_tls_version                 = "TLS1_2"
  https_traffic_only_enabled      = true
  shared_access_key_enabled       = false
  allow_nested_items_to_be_public = false
  default_to_oauth_authentication = true
  tags                            = local.tags
  # Explicit trusted operator/runner public egress allowlist; no open Internet access.
  network_rules {
    default_action = "Deny"
    bypass         = ["None"]
    ip_rules       = var.state_allowed_ips
  }
  blob_properties {
    versioning_enabled = true
    delete_retention_policy {
      days = 14
    }
    container_delete_retention_policy {
      days = 14
    }
  }
}
resource "azurerm_role_assignment" "bootstrap_state" {
  scope                = azurerm_storage_account.state.id
  role_definition_name = "Storage Blob Data Contributor"
  principal_id         = data.azurerm_client_config.current.object_id
}
resource "azurerm_storage_container" "state" {
  for_each              = var.environments
  name                  = "tfstate-${each.key}"
  storage_account_id    = azurerm_storage_account.state.id
  container_access_type = "private"
  depends_on            = [azurerm_role_assignment.bootstrap_state]
}
module "github_identity" {
  for_each            = local.principals
  source              = "../modules/identity"
  name                = "id-tradeops-gh-${each.key}"
  resource_group_name = module.shared.name
  location            = var.location
  tags                = local.tags
}
resource "azurerm_federated_identity_credential" "github" {
  for_each            = local.principals
  name                = "github-environment"
  resource_group_name = module.shared.name
  parent_id           = module.github_identity[each.key].id
  audience            = ["api://AzureADTokenExchange"]
  issuer              = "https://token.actions.githubusercontent.com"
  subject             = "repo:${var.github_repository}:environment:${each.key}"
}
resource "azurerm_role_assignment" "infra_contributor" {
  for_each                         = var.environments
  scope                            = module.environment[each.key].id
  role_definition_name             = "Contributor"
  principal_id                     = module.github_identity["infra-${each.key}"].principal_id
  skip_service_principal_aad_check = true
}
resource "azurerm_role_assignment" "infra_rbac" {
  for_each                         = var.environments
  scope                            = module.environment[each.key].id
  role_definition_name             = "Role Based Access Control Administrator"
  principal_id                     = module.github_identity["infra-${each.key}"].principal_id
  skip_service_principal_aad_check = true
}
resource "azurerm_role_assignment" "plan_reader" {
  for_each                         = var.environments
  scope                            = module.environment[each.key].id
  role_definition_name             = "Reader"
  principal_id                     = module.github_identity["plan-${each.key}"].principal_id
  skip_service_principal_aad_check = true
}
resource "azurerm_role_assignment" "state" {
  for_each = { for k,v in local.principals : k => v if contains(["plan","infra"],v.role) }
  scope                            = "${azurerm_storage_account.state.id}/blobServices/default/containers/${azurerm_storage_container.state[each.value.env].name}"
  role_definition_name             = "Storage Blob Data Contributor"
  principal_id                     = module.github_identity[each.key].principal_id
  skip_service_principal_aad_check = true
}
resource "azurerm_role_assignment" "acr_read" {
  for_each = { for k,v in local.principals : k => v if contains(["plan","infra"],v.role) }
  scope                            = module.acr.id
  role_definition_name             = "Reader"
  principal_id                     = module.github_identity[each.key].principal_id
  skip_service_principal_aad_check = true
}
resource "azurerm_role_assignment" "state_account_read" {
  for_each = { for k,v in local.principals : k => v if contains(["plan","infra"],v.role) }
  scope                            = azurerm_storage_account.state.id
  role_definition_name             = "Reader"
  principal_id                     = module.github_identity[each.key].principal_id
  skip_service_principal_aad_check = true
}
resource "azurerm_role_assignment" "acr_rbac" {
  for_each                         = var.environments
  scope                            = module.acr.id
  role_definition_name             = "Role Based Access Control Administrator"
  principal_id                     = module.github_identity["infra-${each.key}"].principal_id
  skip_service_principal_aad_check = true
}
resource "azurerm_role_assignment" "release_acr" {
  scope                            = module.acr.id
  role_definition_name             = "AcrPush"
  principal_id                     = module.github_identity["release"].principal_id
  skip_service_principal_aad_check = true
}

resource "azurerm_role_assignment" "deploy_acr_pull" {
  for_each                         = var.environments
  scope                            = module.acr.id
  role_definition_name             = "AcrPull"
  principal_id                     = module.github_identity["deploy-${each.key}"].principal_id
  skip_service_principal_aad_check = true
}

resource "azurerm_role_assignment" "release_deploy_acr_read" {
  for_each = { for k,v in local.principals : k => v if contains(["release","deploy"],v.role) }
  scope                            = module.acr.id
  role_definition_name             = "Reader"
  principal_id                     = module.github_identity[each.key].principal_id
  skip_service_principal_aad_check = true
}
