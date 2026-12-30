variable "project_name" { type = string }
variable "resource_group_name" { type = string }
variable "resource_group_id" { type = string }
variable "location" { type = string }
variable "github_oidc_prefix" { type = string }
variable "tfstate_storage_account_id" { type = string }
variable "tags" { type = map(string) }
