variable "environment" { type = string }
variable "resource_group_name" { type = string }
variable "shared_resource_group" { type = string }
variable "acr_name" { type = string }
variable "name_suffix" { type = string }
variable "address_space" { type = string }
variable "subnet_prefix" { type = string }
variable "aks_admin_group_ids" { type = list(string) }
variable "deploy_principal_id" { type = string }
variable "authorized_ip_ranges" {
  description = "Explicit trusted administrator/runner public IPv4 CIDRs (/24 or narrower)."
  type        = list(string)
  validation {
    condition = length(var.authorized_ip_ranges) > 0 && alltrue([
      for ip in var.authorized_ip_ranges :
      can(cidrnetmask(ip)) && try(tonumber(split("/", ip)[1]) >= 24, false)
    ])
    error_message = "A non-empty trusted IPv4 CIDR list (/24 or narrower) is required; unrestricted AKS API access is prohibited."
  }
}
variable "vm_size" { type = string }
variable "min_count" { type = number }
variable "max_count" { type = number }
variable "sku_tier" { type = string }
