variable "subscription_id" { type = string }
variable "location" { type = string }
variable "state_account_name" { type = string }
variable "acr_name" { type = string }
variable "github_repository" {
  type        = string
  description = "Exact GitHub owner/repository; case-sensitive OIDC subject."
}
variable "environments" {
  type    = set(string)
  default = ["dev"]
  validation {
    condition = alltrue([for env in var.environments : contains(["dev", "qa", "uat", "prod"], env)])
    error_message = "Choose dev, qa, uat or prod."
  }
}

variable "state_allowed_ips" {
  description = "Trusted public IPv4 egress addresses or /24-/30 CIDRs, including the bootstrap operator. Use plain IPv4 for a single address."
  type        = set(string)
  validation {
    condition = length(var.state_allowed_ips) > 0 && alltrue([
      for ip in var.state_allowed_ips :
      strcontains(ip, "/") ? (can(cidrnetmask(ip)) && try(tonumber(split("/", ip)[1]) >= 24 && tonumber(split("/", ip)[1]) <= 30, false)) : can(cidrnetmask("${ip}/32"))
    ])
    error_message = "Supply explicit trusted IPv4 addresses or /24-/30 ranges; open-to-Internet rules are not allowed."
  }
}
