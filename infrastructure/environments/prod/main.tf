module "platform" {
  source                = "../../modules/platform"
  environment           = "prod"
  resource_group_name   = "rg-tradeops-prod"
  shared_resource_group = var.shared_resource_group
  acr_name              = var.acr_name
  name_suffix           = var.name_suffix
  address_space         = "10.40.0.0/16"
  subnet_prefix         = "10.40.1.0/24"
  aks_admin_group_ids   = var.aks_admin_group_ids
  deploy_principal_id   = var.deploy_principal_id
  authorized_ip_ranges  = var.authorized_ip_ranges
  vm_size               = var.vm_size
  min_count             = 2
  max_count             = 5
  sku_tier              = "Standard"
}
