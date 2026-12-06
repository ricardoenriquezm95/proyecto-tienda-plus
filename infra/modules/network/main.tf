# ---------------- Red virtual ----------------
resource "azurerm_virtual_network" "this" {
  name                = "vnet-${var.project_name}"
  resource_group_name = var.resource_group_name
  location            = var.location
  address_space       = [var.vnet_cidr]
  tags                = var.tags
}

# ---------------- Subredes ----------------
# Subred "publica": para las peticiones
resource "azurerm_subnet" "aca" {
  name                 = "snet-aca-public"
  resource_group_name  = var.resource_group_name
  virtual_network_name = azurerm_virtual_network.this.name
  address_prefixes     = [var.aca_subnet_cidr]

  delegation {
    name = "aca-delegation"
    service_delegation {
      name    = "Microsoft.App/environments"
      actions = ["Microsoft.Network/virtualNetworks/subnets/join/action"]
    }
  }
}

# Subred privada: sin salida a Internet, reservada para servicios
resource "azurerm_subnet" "private" {
  name                 = "snet-private-data"
  resource_group_name  = var.resource_group_name
  virtual_network_name = azurerm_virtual_network.this.name
  address_prefixes     = [var.private_subnet_cidr]
}

# ---------------- Tablas de enrutamiento ----------------
resource "azurerm_route_table" "public" {
  name                = "rt-${var.project_name}-public"
  resource_group_name = var.resource_group_name
  location            = var.location
  tags                = var.tags

  route {
    name           = "default-to-internet"
    address_prefix = "0.0.0.0/0"
    next_hop_type  = "Internet"
  }
}

resource "azurerm_subnet_route_table_association" "aca" {
  subnet_id      = azurerm_subnet.aca.id
  route_table_id = azurerm_route_table.public.id
}

# Privada: todo el trafico hacia Internet se descarta 
resource "azurerm_route_table" "private" {
  name                = "rt-${var.project_name}-private"
  resource_group_name = var.resource_group_name
  location            = var.location
  tags                = var.tags

  route {
    name           = "block-internet"
    address_prefix = "0.0.0.0/0"
    next_hop_type  = "None"
  }
}

resource "azurerm_subnet_route_table_association" "private" {
  subnet_id      = azurerm_subnet.private.id
  route_table_id = azurerm_route_table.private.id
}

# ---------------- Grupos de seguridad de red (minimo privilegio) ----------------
# Reglas definidas "inline": cualquier regla añadida o modificada a mano en el
# portal aparecera como drift en terraform plan.
resource "azurerm_network_security_group" "aca" {
  name                = "nsg-${var.project_name}-aca"
  resource_group_name = var.resource_group_name
  location            = var.location
  tags                = var.tags

  security_rule {
    name                       = "allow-web-inbound"
    description                = "configuracion para HTTP/HTTPS"
    priority                   = 100
    direction                  = "Inbound"
    access                     = "Allow"
    protocol                   = "Tcp"
    source_port_range          = "*"
    destination_port_ranges    = ["80", "443"]
    source_address_prefix      = var.allowed_ingress
    destination_address_prefix = var.aca_subnet_cidr
  }

  security_rule {
    name                       = "allow-azure-lb-probes"
    description                = "Permiso para Health check del balanceador"
    priority                   = 110
    direction                  = "Inbound"
    access                     = "Allow"
    protocol                   = "Tcp"
    source_port_range          = "*"
    destination_port_range     = "30000-32767"
    source_address_prefix      = "AzureLoadBalancer"
    destination_address_prefix = var.aca_subnet_cidr
  }

  security_rule {
    name                       = "deny-all-other-internet-inbound"
    description                = "Bloquea cualquier otro acceso desde Internet"
    priority                   = 4000
    direction                  = "Inbound"
    access                     = "Deny"
    protocol                   = "*"
    source_port_range          = "*"
    destination_port_range     = "*"
    source_address_prefix      = "Internet"
    destination_address_prefix = "*"
  }
}

resource "azurerm_subnet_network_security_group_association" "aca" {
  subnet_id                 = azurerm_subnet.aca.id
  network_security_group_id = azurerm_network_security_group.aca.id
}

resource "azurerm_network_security_group" "private" {
  name                = "nsg-${var.project_name}-private"
  resource_group_name = var.resource_group_name
  location            = var.location
  tags                = var.tags

  security_rule {
    name                       = "allow-postgres-from-aca"
    description                = "Solo la subred de la app puede llegar a la capa de datos"
    priority                   = 100
    direction                  = "Inbound"
    access                     = "Allow"
    protocol                   = "Tcp"
    source_port_range          = "*"
    destination_port_range     = "5432"
    source_address_prefix      = var.aca_subnet_cidr
    destination_address_prefix = var.private_subnet_cidr
  }

  security_rule {
    name                       = "deny-all-inbound"
    priority                   = 4000
    direction                  = "Inbound"
    access                     = "Deny"
    protocol                   = "*"
    source_port_range          = "*"
    destination_port_range     = "*"
    source_address_prefix      = "*"
    destination_address_prefix = "*"
  }
}

resource "azurerm_subnet_network_security_group_association" "private" {
  subnet_id                 = azurerm_subnet.private.id
  network_security_group_id = azurerm_network_security_group.private.id
}
