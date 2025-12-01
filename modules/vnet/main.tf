# =============================
# File: environments/dev/main.tf
# =============================
# resource "azurerm_network_security_group" "app_nsg" {
#   name                = "nsg-app"
#   location            = azurerm_resource_group.this.location
#   resource_group_name = azurerm_resource_group.this.name
# }

# resource "azurerm_network_security_group" "db_nsg" {
#   name                = "nsg-db"
#   location            = azurerm_resource_group.this.location
#   resource_group_name = azurerm_resource_group.this.name
# }
resource "azurerm_virtual_network" "this" {
  name                = var.vnet_name
  address_space       = [var.vnet_address_space]
  location            = var.location
  resource_group_name = var.resource_group_name
  tags                = var.tags
}

resource "azurerm_subnet" "jumpserver" {
  name                 = "subnet-jumpserver"
  resource_group_name  =var.resource_group_name  #pass the output result of resource group
  virtual_network_name = azurerm_virtual_network.this.name #pass the output result of vnet
  address_prefixes     = [var.subnet_jumpserver_prefix]
  # lifecycle {
  #   prevent_destroy = true
  # }
}

resource "azurerm_subnet" "app" {
  name                 = "subnet-app"
  resource_group_name  = var.resource_group_name
  virtual_network_name = azurerm_virtual_network.this.name
  address_prefixes     = [var.subnet_app_prefix]
}

resource "azurerm_subnet" "db" {
  name                 = "subnet-db"
  resource_group_name  = var.resource_group_name
  virtual_network_name = azurerm_virtual_network.this.name
  address_prefixes     = [var.subnet_db_prefix]
}
resource "azurerm_subnet" "appgateway" {
  name                 = "subnet-appgateway"
  resource_group_name  = var.resource_group_name  #pass the output result of resource group
  virtual_network_name = azurerm_virtual_network.this.name #pass the output result of vnet
  address_prefixes     = [var.subnet_appgateway_prefix]

}

# resource "azurerm_subnet_network_security_group_association" "app_nsg_assoc" {
#   subnet_id                 = azurerm_subnet.app.id
#   network_security_group_id = azurerm_network_security_group.app_nsg.id
# }

# resource "azurerm_subnet_network_security_group_association" "db_nsg_assoc" {
#   subnet_id                 = azurerm_subnet.db.id
#   network_security_group_id = azurerm_network_security_group.db_nsg.id
# }

# resource "azurerm_network_security_rule" "allow_app_to_db" {
#   name                        = "AllowAppToDB"
#   priority                    = 100
#   direction                   = "Inbound"
#   access                      = "Allow"
#   protocol                    = "Tcp"
#   source_port_range           = "*" # <==== ADD THIS LINE
#   source_address_prefix       = azurerm_subnet.app.address_prefixes[0]
#   destination_address_prefix  = azurerm_subnet.db.address_prefixes[0]
#   destination_port_range      = "1433" # SQL
#   resource_group_name         = azurerm_resource_group.this.name
#   network_security_group_name = azurerm_network_security_group.db_nsg.name
# }