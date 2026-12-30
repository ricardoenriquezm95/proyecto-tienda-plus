variable "project_name" { type = string }
variable "resource_group_name" { type = string }
variable "location" { type = string }
variable "aca_subnet_id" { type = string }
variable "image_registry" { type = string }
variable "image_tag" { type = string }
variable "cpu" { type = number }
variable "memory" { type = string }
variable "min_replicas" { type = number }
variable "max_replicas" { type = number }
variable "tags" { type = map(string) }

variable "databases" {
  type = map(object({
    host = string
    user = string
    name = string
  }))
}

variable "db_passwords" {
  type      = map(string)
  sensitive = true
}

variable "admin_token" {
  type      = string
  sensitive = true
}

variable "internal_api_token" {
  type      = string
  sensitive = true
}
