module "platform" {
  source                = "../../modules/platform"
  environment           = "uat"
  resource_group_name   = "rg-tradeops-uat"
  shared_resource_group = var.shared_resource_group
  acr_name              = var.acr_name
  name_suffix           = var.name_suffix
  address_space         = "10.30.0.0/16"
  subnet_prefix         = "10.30.1.0/24"
  aks_admin_group_ids   = var.aks_admin_group_ids
  deploy_principal_id   = var.deploy_principal_id
  authorized_ip_ranges  = var.authorized_ip_ranges
  vm_size               = var.vm_size
  min_count             = 1
  max_count             = 3
  sku_tier              = "Free"
}
