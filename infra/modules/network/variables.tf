variable "project_name" { type = string }
variable "resource_group_name" { type = string }
variable "location" { type = string }
variable "vnet_cidr" { type = string }
variable "aca_subnet_cidr" { type = string }
variable "private_subnet_cidr" { type = string }
variable "allowed_ingress" { type = string }
variable "tags" { type = map(string) }
