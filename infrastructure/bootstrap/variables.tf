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
  default = ["dev", "qa", "uat", "prod"]
  validation {
    condition = alltrue([for env in var.environments : contains(["dev", "qa", "uat", "prod"], env)])
    error_message = "Choose dev, qa, uat or prod."
  }
}
