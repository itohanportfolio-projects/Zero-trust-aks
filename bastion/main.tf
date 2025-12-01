terraform {
  required_providers {
    azurerm = {
      source  = "hashicorp/azurerm"
      version = ">= 4.0.0"
    }
  }

  required_version = ">= 1.11.3"
}

provider "azurerm" {
  features {}
  subscription_id = "28bd0151-49a1-4f64-98dd-83e52a36c026"
  # tenant_id       = "your-tenant-id"
  # client_id       = "your-client-id"
  # client_secret   = "your-client-secret"
}

# Create Subnet for Azure Bastion
resource "azurerm_subnet" "bastion_subnet" {
  name                 = "AzureBastionSubnet"
  resource_group_name  = var.resource_group_name
  virtual_network_name = var.vnet_name
  address_prefixes     = [var.address_prefixes]
}

resource "azurerm_subnet" "jumpserver" {
  name                 = "subnet-jumpserver"
  resource_group_name  = var.resource_group_name #pass the output result of resource group
  virtual_network_name = var.vnet_name           #pass the output result of vnet
  address_prefixes     = [var.subnet_jumpserver_prefix]
}

resource "azurerm_network_security_group" "jumpserver_nsg" {
  name                = "nsg-jumpserver"
  location            = var.location
  resource_group_name = var.resource_group_name
}

resource "azurerm_subnet_network_security_group_association" "jumpserver_nsg_assoc" {
  subnet_id                 = azurerm_subnet.jumpserver.id
  network_security_group_id = azurerm_network_security_group.jumpserver_nsg.id
}
# Create Public IP for Azure Bastion
resource "azurerm_public_ip" "bastion_pip" {
  name                = "bastion-dev-pip"
  location            = var.location
  resource_group_name = var.resource_group_name
  allocation_method   = "Static"
  sku                 = "Standard"
}

# Create Azure Bastion Host
resource "azurerm_bastion_host" "bastion" {
  name                = "dev-bastion"
  location            = var.location
  resource_group_name = var.resource_group_name

  ip_configuration {
    name                 = "configuration"
    subnet_id            = azurerm_subnet.bastion_subnet.id
    public_ip_address_id = azurerm_public_ip.bastion_pip.id
  }
}


resource "azurerm_linux_virtual_machine" "jumpserver" {
  name                = "jumpserver"
  location            = var.location
  resource_group_name = var.resource_group_name
  size                = "Standard_B2s"
  custom_data         = base64encode(templatefile("${path.module}/../bastion/install.sh", {}))
  admin_username      = "adminuser"
  network_interface_ids = [
    azurerm_network_interface.jumpserver-nic.id,
  ]

  admin_ssh_key {
    username   = "adminuser"
    public_key = file("~/.ssh/id_rsa.pub")
  }

  os_disk {
    caching              = "ReadWrite"
    storage_account_type = "Standard_LRS"
  }

  source_image_reference {
    publisher = "Canonical"
    offer     = "0001-com-ubuntu-server-jammy"
    sku       = "22_04-lts"
    version   = "latest"
  }
}

#create jumpserver in aks app subnet
resource "azurerm_network_interface" "jumpserver-nic" {
  name                = "jumpserver-nic"
  location            = var.location
  resource_group_name = var.resource_group_name
  ip_configuration {
    name                          = "internal"
    subnet_id                     = azurerm_subnet.jumpserver.id
    private_ip_address_allocation = "Dynamic"
  }
}
#Allow bastion to jump server network security rule
resource "azurerm_network_security_rule" "allow_bastion_to_jumpserver" {
  name                        = "AllowBastionToJumpserver"
  priority                    = 200
  direction                   = "Inbound"
  access                      = "Allow"
  protocol                    = "Tcp"
  source_port_range           = "*" # <==== ADD THIS LINE
  source_address_prefix       = azurerm_subnet.bastion_subnet.address_prefixes[0]
  destination_address_prefix  = azurerm_subnet.jumpserver.address_prefixes[0]
  destination_port_range      = "22" # SSH
  resource_group_name         = var.resource_group_name
  network_security_group_name = azurerm_network_security_group.jumpserver_nsg.name
}
