variable "location" {
  description = "Region de Azure. Debe estar en la Union Europea (RGPD)"
  type        = string
  default     = "westeurope"
}

variable "sql_location" {
  description = "Region de Azure SQL. Debe estar en la Union Europea (RGPD)"
  type        = string
  default     = "westeurope"
}

variable "project_name" {
  description = "Prefijo para nombrar los recursos"
  type        = string
  default     = "tienda-plus"
}

# ---------------- Red ----------------
variable "vnet_cidr" {
  type    = string
  default = "10.0.0.0/16"
}

variable "aca_subnet_cidr" {
  description = "Subred publica delegada al entorno de Container Apps"
  type        = string
  default     = "10.0.0.0/23"
}

variable "private_subnet_cidr" {
  description = "Subred privada sin salida a Internet (para manejod e datos interno)"
  type        = string
  default     = "10.0.2.0/24"
}

variable "allowed_ingress" {
  description = "Origen permitido hacia la app en el NSG."
  type        = string
  default     = "Internet"

  validation {
    condition     = var.allowed_ingress != "*" && var.allowed_ingress != "0.0.0.0/0" && var.allowed_ingress != "Any"
    error_message = "No se permite '*', 'Any' ni 0.0.0.0/0 (mínimo privilegio)."
  }
}

# ---------------- Container apps ----------------
variable "container_image" {
  description = "Imagen de la app"
  type        = string
  default     = "mcr.microsoft.com/k8se/quickstart:latest"
}

variable "app_port" {
  description = "Puerto en el que escucha el contenedor"
  type        = number
  default     = 80
}

variable "cpu" {
  description = "cantidad de CPU"
  type        = number
  default     = 0.25
}

variable "memory" {
  description = "Memoria del contenedor acorde a la cantidad de CPU"
  type        = string
  default     = "0.5Gi"
}

variable "min_replicas" {
  description = "Sin trafico no escala"
  type        = number
  default     = 0
}

variable "max_replicas" {
  type    = number
  default = 1
}

# ---------------- Secretos (GitHub Secrets / secrets.auto.tfvars local) ----------------
variable "db_password" {
  type      = string
  sensitive = true
}
