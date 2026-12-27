variable "project_name" { type = string }
variable "resource_group_name" { type = string }
variable "location" { type = string }
variable "tags" { type = map(string) }

variable "db_password" {
  type      = string
  sensitive = true
}
