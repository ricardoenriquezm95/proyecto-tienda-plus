variable "project_name" { type = string }
variable "resource_group_name" { type = string }
variable "location" { type = string }
variable "aca_subnet_id" { type = string }
variable "container_image" { type = string }
variable "app_port" { type = number }
variable "cpu" { type = number }
variable "memory" { type = string }
variable "min_replicas" { type = number }
variable "max_replicas" { type = number }
variable "storage_account_name" { type = string }
variable "share_name" { type = string }
variable "tags" { type = map(string) }

variable "storage_account_key" {
  type      = string
  sensitive = true
}
