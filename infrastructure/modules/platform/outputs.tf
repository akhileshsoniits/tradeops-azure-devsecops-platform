output "aks_name" { value = module.aks.name }
output "resource_group" { value = data.azurerm_resource_group.env.name }
output "acr_login_server" { value = data.azurerm_container_registry.shared.login_server }
output "key_vault_name" { value = module.key_vault.name }
output "workload_client_id" { value = module.workload_identity.client_id }
