data "azurerm_client_config" "current" {}
data "azurerm_resource_group" "env" {
  name = var.resource_group_name
}
data "azurerm_container_registry" "shared" {
  name                = var.acr_name
  resource_group_name = var.shared_resource_group
}
locals {
  prefix = "tradeops-${var.environment}"
  tags = {
    Project     = "TradeOps360"
    Environment = var.environment
    ManagedBy   = "Terraform"
    Purpose     = "SyntheticPortfolioLab"
  }
}
module "network" {
  source              = "../network"
  name                = "${local.prefix}-vnet"
  resource_group_name = data.azurerm_resource_group.env.name
  location            = data.azurerm_resource_group.env.location
  address_space       = var.address_space
  subnet_prefix       = var.subnet_prefix
  tags                = local.tags
}
module "identity" {
  source              = "../identity"
  name                = "${local.prefix}-aks-mi"
  resource_group_name = data.azurerm_resource_group.env.name
  location            = data.azurerm_resource_group.env.location
  tags                = local.tags
}
resource "azurerm_role_assignment" "network" {
  scope                = module.network.subnet_id
  role_definition_name = "Network Contributor"
  principal_id         = module.identity.principal_id
  skip_service_principal_aad_check = true
}
module "monitoring" {
  source              = "../monitoring"
  name                = "${local.prefix}-law-${var.name_suffix}"
  resource_group_name = data.azurerm_resource_group.env.name
  location            = data.azurerm_resource_group.env.location
  tags                = local.tags
}
module "key_vault" {
  source              = "../key-vault"
  name                = "kv-to-${var.environment}-${var.name_suffix}"
  resource_group_name = data.azurerm_resource_group.env.name
  location            = data.azurerm_resource_group.env.location
  tenant_id           = data.azurerm_client_config.current.tenant_id
  tags                = local.tags
}
module "aks" {
  source                = "../aks"
  name                  = "${local.prefix}-aks"
  resource_group_name   = data.azurerm_resource_group.env.name
  location              = data.azurerm_resource_group.env.location
  subnet_id             = module.network.subnet_id
  identity_id           = module.identity.id
  tenant_id             = data.azurerm_client_config.current.tenant_id
  admin_group_ids       = var.aks_admin_group_ids
  workspace_id          = module.monitoring.id
  vm_size               = var.vm_size
  min_count             = var.min_count
  max_count             = var.max_count
  authorized_ip_ranges  = var.authorized_ip_ranges
  sku_tier              = var.sku_tier
  tags                  = local.tags
  depends_on            = [azurerm_role_assignment.network]
}
resource "azurerm_role_assignment" "acr_pull" {
  scope                = data.azurerm_container_registry.shared.id
  role_definition_name = "AcrPull"
  principal_id         = module.aks.kubelet_principal_id
  skip_service_principal_aad_check = true
}
resource "azurerm_role_assignment" "deploy_get_credentials" {
  scope                = module.aks.id
  role_definition_name = "Azure Kubernetes Service Cluster User Role"
  principal_id         = var.deploy_principal_id
  skip_service_principal_aad_check = true
}
resource "azurerm_role_assignment" "deploy_namespace" {
  scope                = "${module.aks.id}/namespaces/tradeops"
  role_definition_name = "Azure Kubernetes Service RBAC Writer"
  principal_id         = var.deploy_principal_id
  skip_service_principal_aad_check = true
}
# An example pod identity is available for a future Key Vault-backed workload.
# No credentials or application secrets are created by this demo.
module "workload_identity" {
  source              = "../identity"
  name                = "${local.prefix}-trade-mi"
  resource_group_name = data.azurerm_resource_group.env.name
  location            = data.azurerm_resource_group.env.location
  tags                = local.tags
}
resource "azurerm_federated_identity_credential" "workload" {
  name                = "trade-api"
  resource_group_name = data.azurerm_resource_group.env.name
  parent_id           = module.workload_identity.id
  audience            = ["api://AzureADTokenExchange"]
  issuer              = module.aks.oidc_issuer_url
  subject             = "system:serviceaccount:tradeops:trade-service"
}
resource "azurerm_role_assignment" "vault_reader" {
  scope                = module.key_vault.id
  role_definition_name = "Key Vault Secrets User"
  principal_id         = module.workload_identity.principal_id
  skip_service_principal_aad_check = true
}
