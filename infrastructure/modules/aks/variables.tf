variable "name" { type = string }
variable "resource_group_name" { type = string }
variable "location" { type = string }
variable "subnet_id" { type = string }
variable "identity_id" { type = string }
variable "tenant_id" { type = string }
variable "admin_group_ids" { type = list(string) }
variable "workspace_id" { type = string }
variable "vm_size" { type = string }
variable "min_count" { type = number }
variable "max_count" { type = number }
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
variable "sku_tier" { type = string }
variable "tags" { type = map(string) }
