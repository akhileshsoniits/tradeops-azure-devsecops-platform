output "shared_resource_group" { value = module.shared.name }
output "state_account_name" { value = azurerm_storage_account.state.name }
output "acr_name" { value = module.acr.name }
output "acr_login_server" { value = module.acr.login_server }
output "github_client_ids" { value = { for name,identity in module.github_identity : name => identity.client_id } }
output "deploy_principal_ids" { value = { for env in var.environments : env => module.github_identity["deploy-${env}"].principal_id } }
