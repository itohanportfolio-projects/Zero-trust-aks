# =============================
# File: environments/dev/main.tf
# =============================

# =============================
# Cost Estimation Module
# =============================
# module "cost_estimator" {
#   source = "./modules/cost_estimator"
  
#   deployment_type = "hybrid" # Options: "aks", "container_apps", "hybrid"
#   azure_region    = var.location
  
#   # AKS Configuration
#   aks_sku_tier         = "Free" # or "Standard" for production
#   aks_node_count_avg   = 2      # Average node count (for cost calculation)
#   aks_os_disk_size_gb  = 40
#   aks_load_balancer_sku = "Basic"
  
#   # Container Apps Configuration
#   # Extract from var.container_apps if needed
#   container_apps_config = {
#     for k, v in var.container_apps : k => {
#       vcpu            = try(tonumber(try(v.cpu, "1.0")), 1.0)
#       memory_gb       = try(tonumber(replace(try(v.memory, "2Gi"), "Gi", "")), 2)
#       min_replicas    = try(v.min_replicas, 2)
#       max_replicas    = try(v.max_replicas, 10)
#       monthly_requests = try(v.monthly_requests, 1000000) # Estimate based on your traffic
#     }
#   }
  
#   # Infrastructure Components
#   enable_app_gateway  = true
#   enable_acr          = true
#   enable_key_vault    = true
#   enable_private_dns  = true
#   enable_public_dns   = true
#   enable_jump_server  = true
  
#   # Storage
#   storage_account_size_gb = 10
  
#   # Monitoring (estimated usage)
#   log_analytics_ingestion_gb = 20
#   app_insights_ingestion_gb  = 10
  
#   # Data Transfer
#   data_transfer_gb = 50
# }

#create resource group and vnet
resource "azurerm_resource_group" "this" {
  name     = var.resource_group_name
  location = var.location
}

# resource "azurerm_virtual_network" "this" {
#   name                = var.vnet_name
#   address_space       = [var.vnet_address_space]
#   location            = azurerm_resource_group.this.location
#   resource_group_name = azurerm_resource_group.this.name
#   tags                = var.tags
# }

#create nsgs
resource "azurerm_network_security_group" "app_nsg" {
  name                = "nsg-app"
  location            = azurerm_resource_group.this.location
  resource_group_name = azurerm_resource_group.this.name
}

resource "azurerm_network_security_group" "db_nsg" {
  name                = "nsg-db"
  location            = azurerm_resource_group.this.location
  resource_group_name = azurerm_resource_group.this.name
}

resource "azurerm_network_security_group" "jumpserver_nsg" {
  name                = "nsg-jumpserver"
  location            = azurerm_resource_group.this.location
  resource_group_name = azurerm_resource_group.this.name
}
resource "azurerm_network_security_group" "appgateway_nsg" {
  name                = "nsg-appgateway"
  location            = azurerm_resource_group.this.location
  resource_group_name = azurerm_resource_group.this.name
}
resource "azurerm_network_security_group" "apim_nsg" {
  name                = "nsg-apim"
  location            = azurerm_resource_group.this.location
  resource_group_name = azurerm_resource_group.this.name
}

resource "azurerm_subnet" "jumpserver" {
  name                 = "subnet-jumpserver"
  resource_group_name  = azurerm_resource_group.this.name #pass the output result of resource group
  virtual_network_name = module.vnet.vnet_name            #pass the output result of vnet
  address_prefixes     = [var.subnet_jumpserver_prefix]
}

resource "azurerm_subnet" "app" {
  name                 = "subnet-app"
  resource_group_name  = azurerm_resource_group.this.name
  virtual_network_name = module.vnet.vnet_name
  address_prefixes     = [var.subnet_app_prefix]
}

resource "azurerm_subnet" "db" {
  name                 = "subnet-db"
  resource_group_name  = azurerm_resource_group.this.name
  virtual_network_name = module.vnet.vnet_name
  address_prefixes     = [var.subnet_db_prefix]
}
resource "azurerm_subnet" "appgateway" {
  name                 = "subnet-appgateway"
  resource_group_name  = azurerm_resource_group.this.name #pass the output result of resource group
  virtual_network_name = module.vnet.vnet_name            #pass the output result of vnet
  address_prefixes     = [var.subnet_appgateway_prefix]

}
resource "azurerm_subnet" "apim" {
  name                 = "subnet-apim"
  resource_group_name  = azurerm_resource_group.this.name #pass the output result of resource group
  virtual_network_name = module.vnet.vnet_name            #pass the output result of vnet
  address_prefixes     = [var.subnet_apim_prefix]

}
#nsg association
resource "azurerm_subnet_network_security_group_association" "app_nsg_assoc" {
  subnet_id                 = azurerm_subnet.app.id
  network_security_group_id = azurerm_network_security_group.app_nsg.id
}

resource "azurerm_subnet_network_security_group_association" "db_nsg_assoc" {
  subnet_id                 = azurerm_subnet.db.id
  network_security_group_id = azurerm_network_security_group.db_nsg.id
}
resource "azurerm_subnet_network_security_group_association" "jumpserver_nsg_assoc" {
  subnet_id                 = azurerm_subnet.jumpserver.id
  network_security_group_id = azurerm_network_security_group.jumpserver_nsg.id
}
resource "azurerm_subnet_network_security_group_association" "appgw_nsg_assoc" {
  subnet_id                 = azurerm_subnet.appgateway.id
  network_security_group_id = azurerm_network_security_group.appgateway_nsg.id
}
resource "azurerm_subnet_network_security_group_association" "apim_nsg_assoc" {
  subnet_id                 = azurerm_subnet.apim.id
  network_security_group_id = azurerm_network_security_group.apim_nsg.id
}
# resource "azurerm_network_security_rule" "Allow-AppGW-GatewayManager" {
#   name                        = "Allow-GatewayManager-Probes"
#   priority                    = 100
#   direction                   = "Inbound"
#   access                      = "Allow"
#   protocol                    = "Tcp"
#   source_address_prefix       = "GatewayManager"   
#   destination_address_prefix  = "*"
#   source_port_range           = "*"
#   destination_port_ranges     = ["65200-65535"]
#   resource_group_name         = azurerm_resource_group.this.name
#   network_security_group_name = azurerm_network_security_group.appgateway_nsg.name
# }

# resource "azurerm_subnet_network_security_group_association" "appgateway_nsg_assoc" {
#   subnet_id                 = azurerm_subnet.appgateway.id
#   network_security_group_id = azurerm_network_security_group.appgateway_nsg.id
# }

#security rule
resource "azurerm_network_security_rule" "allow_internal_to_ingress" {
  name                        = "AllowInternalToIngress"
  priority                    = 200
  direction                   = "Inbound"
  access                      = "Allow"
  protocol                    = "Tcp"
  source_port_range           = "*"
  source_address_prefix       = "10.10.0.0/16"
  destination_address_prefix  = "*"
  destination_port_ranges     = ["80", "443"]
  resource_group_name         = azurerm_resource_group.this.name
  network_security_group_name = azurerm_network_security_group.app_nsg.name
}

resource "azurerm_network_security_rule" "allow_app_to_db" {
  name                        = "AllowAppToDB"
  priority                    = 100
  direction                   = "Inbound"
  access                      = "Allow"
  protocol                    = "Tcp"
  source_port_range           = "*" # <=== ADD THIS LINE
  source_address_prefix       = var.subnet_app_prefix
  destination_address_prefix  = var.subnet_db_prefix
  destination_port_range      = "1433" # SQL
  resource_group_name         = azurerm_resource_group.this.name
  network_security_group_name = azurerm_network_security_group.db_nsg.name
}
resource "azurerm_network_security_rule" "appgw_infra_inbound" {
  name                        = "Allow-AppGW-Infra"
  priority                    = 100
  direction                   = "Inbound"
  access                      = "Allow"
  protocol                    = "Tcp"
  source_port_range           = "*"
  destination_port_ranges     = ["65200-65535"]
  source_address_prefix       = "Internet"
  destination_address_prefix  = "*"
  resource_group_name         = azurerm_resource_group.this.name
  network_security_group_name = azurerm_network_security_group.appgateway_nsg.name
}

# Allow internal clients (VNet) to talk to frontend ports 80/443
resource "azurerm_network_security_rule" "appgw_clients" {
  name                        = "Allow-AppGW-Clients"
  priority                    = 110
  direction                   = "Inbound"
  access                      = "Allow"
  protocol                    = "Tcp"
  source_port_range           = "*"
  source_address_prefix       = "VirtualNetwork"
  destination_port_ranges     = ["80", "443"]
  destination_address_prefix  = "*"
  resource_group_name         = var.resource_group_name
  network_security_group_name = azurerm_network_security_group.appgateway_nsg.name
}

# Optional: Allow HTTP/HTTPS traffic to App Gateway
# resource "azurerm_network_security_rule" "Allow-AppGateway-Inbound" {
#       name                       = "Allow-HTTP-HTTPS"
#       priority                   = 120
#       direction                  = "Inbound"
#       access                     = "Allow"
#       protocol                   = "Tcp"
#       source_port_range          = "*"
#       destination_port_ranges    = ["80", "443"]
#       source_address_prefix      = "*"
#       destination_address_prefix = "*"
#       resource_group_name         = azurerm_resource_group.this.name
#       network_security_group_name = azurerm_network_security_group.appgateway_nsg.name
# }
#AKS Cluster (with basic example, production configs can extend)

# resource "azurerm_role_assignment" "aks_acr_attach" {
#   principal_id         = module.aks.kubelet_identity_object_id
#   role_definition_name = "AcrPull"
#   scope                = data.azurerm_container_registry.dev-test.id
# }
# module.service_principal.aks.identity[0].principal_id
# #data
# data "azurerm_container_registry" "dev-test" {
#   name                = "dev-testco" # your ACR name
#   resource_group_name = "rg-dev"     # ACR's actual resource group
# }

# Create Public IP for Azure Bastion
# resource "azurerm_public_ip" "bastion_pip" {
#   name                = "bastion-dev-pip"
#   location            = var.location
#   resource_group_name = var.resource_group_name
#   allocation_method   = "Static"
#   sku                 = "Standard"
# }
#Create Public IP for Jumpserver
resource "azurerm_public_ip" "jumpserver_pip" {
  name                = "jump-server-ip"
  location            = azurerm_resource_group.this.location #use azurerm_resource_group.this to reference the actual rg 
  resource_group_name = azurerm_resource_group.this.name
  allocation_method   = "Static"
  sku                 = "Standard"
}
# # Create Azure Bastion Host
# resource "azurerm_bastion_host" "bastion" {
#   name                = "dev-bastion"
#   location            = var.location
#   resource_group_name = var.resource_group_name

#   ip_configuration {
#     name                 = "configuration"
#     subnet_id            = azurerm_subnet.bastion_subnet.id
#     public_ip_address_id = azurerm_public_ip.bastion_pip.id
#   }
# }
# resource "azurerm_subnet" "apim" {
#   name                 = "subnet-apim"
#   resource_group_name  = var.resource_group_name
#   virtual_network_name = azurerm_virtual_network.vnet.name
#   address_prefixes     = [var.subnet_apim_prefix]
# }
resource "azurerm_public_ip" "windows_server_pip" {
  name                = "windows_server_pip"
  location            = azurerm_resource_group.this.location #use azurerm_resource_group.this to reference the actual rg 
  resource_group_name = azurerm_resource_group.this.name
  allocation_method   = "Static"
  sku                 = "Standard"
}

resource "azurerm_network_interface" "windows_server-nic" {
  name                = "windows_server-nic"
  location            = var.location
  resource_group_name = var.resource_group_name
  ip_configuration {
    name                          = "internal"
    subnet_id                     = azurerm_subnet.jumpserver.id
    private_ip_address_allocation = "Dynamic"
    public_ip_address_id          = azurerm_public_ip.windows_server_pip.id
  }
}


resource "azurerm_linux_virtual_machine" "jumpserver" {
  name                            = "jumpserver"
  location                        = var.location
  resource_group_name             = var.resource_group_name
  size                            = "Standard_B2s"
  custom_data                     = base64encode(templatefile("${path.module}/../dev-test.infra.dev/install.sh", {}))
  admin_username                  = "adminuser"
  admin_password                  = "VMw@re@vRealize123" # Must meet Azure complexity rules
  disable_password_authentication = false

  network_interface_ids = [
    azurerm_network_interface.jumpserver-nic.id,
  ]

  #   # admin_ssh_key {
  #   #   username   = "adminuser"
  #   #   public_key = file("~/.ssh/id_rsa.pub")
  #   # }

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
#network contributor 
# resource "azurerm_role_assignment" "aks_subnet_access" {
#   principal_id         = module.aks.kubelet_identity_object_id # use his for aks image pull from acr
#   role_definition_name = "Network Contributor"
#   scope                = azurerm_subnet.app.id
# }
# module.service_principal.aks.identity[0].principal_id
# #create jumpserver in aks app subnet
resource "azurerm_network_interface" "jumpserver-nic" {
  name                = "jumpserver-nic"
  location            = var.location
  resource_group_name = var.resource_group_name
  ip_configuration {
    name                          = "internal"
    subnet_id                     = azurerm_subnet.jumpserver.id
    private_ip_address_allocation = "Dynamic"
    public_ip_address_id          = azurerm_public_ip.jumpserver_pip.id
  }
}
# #Allow bastion to jump server network security rule
resource "azurerm_network_security_rule" "allow_local_to_jumpserver" {
  name                        = "AllowLocalToJumpserver"
  priority                    = 200
  direction                   = "Inbound"
  access                      = "Allow"
  protocol                    = "Tcp"
  source_port_range           = "*"              # <==== ADD THIS LINE
  source_address_prefix       = "137.220.73.188" #azurerm_subnet.bastion_subnet.address_prefixes[0]
  destination_address_prefix  = azurerm_subnet.jumpserver.address_prefixes[0]
  destination_port_range      = "22" # rssh
  resource_group_name         = var.resource_group_name
  network_security_group_name = azurerm_network_security_group.jumpserver_nsg.name
}

#public dns zone
resource "azurerm_dns_zone" "this" {
  name                = "dev-test.co"
  resource_group_name = azurerm_resource_group.this.name
}
resource "azurerm_dns_a_record" "external" {
  name                = "external"
  zone_name           = azurerm_dns_zone.this.name
  resource_group_name = azurerm_resource_group.this.name
  ttl                 = 300
  records             = ["48.222.243.85"] #ip address of apim
}
#private dnz zone
resource "azurerm_private_dns_zone" "this" {
  name                = "dev-test.internal"
  resource_group_name = azurerm_resource_group.this.name
}

resource "azurerm_private_dns_a_record" "product" {
  name                = "products-api"
  zone_name           = azurerm_private_dns_zone.this.name
  resource_group_name = azurerm_resource_group.this.name
  ttl                 = 300
  records             = ["10.10.4.8"] #ip address of app gateway
}

resource "azurerm_private_dns_a_record" "auth" {
  name                = "auth-api"
  zone_name           = azurerm_private_dns_zone.this.name
  resource_group_name = azurerm_resource_group.this.name
  ttl                 = 300
  records             = ["10.10.4.8"] #ip address of app gateway
}
#private dnz zone
# resource "azurerm_private_dns_zone" "this" {
#   name                = "services.dev.com"
#   resource_group_name = azurerm_resource_group.this.name
# }

# resource "azurerm_private_dns_zone_virtual_network_link" "this" {
#   name                  = "link1"
#   resource_group_name   = azurerm_resource_group.this.name
#   private_dns_zone_name = azurerm_private_dns_zone.this.name
#   virtual_network_id    = "/subscriptions/5f5cdb3f-97e1-430f-9a81-0fb60687767a/resourceGroups/rg-dev-network/providers/Microsoft.Network/virtualNetworks/vnet-dev"
#   registration_enabled  = false
# }
#key vault
# resource "azurerm_key_vault" "dev-test_kv" {
#   name                        = "kv-dev-test-dev"
#   location            = azurerm_resource_group.this.location #use azurerm_resource_group.this to reference the actual rg 
# resource "azurerm_private_dns_a_record" "argocd" {
#   name                = "argocd"
#   zone_name           = azurerm_private_dns_zone.this.name
#   resource_group_name = azurerm_resource_group.this.name
#   ttl                 = 300
#   records             = ["50.85.92.176"]
# }


#not needed for a public dns zone
# resource "azurerm_private_dns_zone_virtual_network_link" "this" {
#   name                  = "link1"
#   resource_group_name   = azurerm_resource_group.this.name
#   private_dns_zone_name = azurerm_private_dns_zone.this.name
#   virtual_network_id    = "/subscriptions/5f5cdb3f-97e1-430f-9a81-0fb60687767a/resourceGroups/rg-dev-network/providers/Microsoft.Network/virtualNetworks/vnet-dev"
#   registration_enabled  = false
# }
#app gateway
# resource "azurerm_public_ip" "appgateway_ip" {
#   name                = "appgatewayIP_new"
#   location            = azurerm_resource_group.this.location
#   resource_group_name = azurerm_resource_group.this.name
#   tenant_id                   = data.azurerm_client_config.current.tenant_id
#   sku_name                    = "standard"

#   purge_protection_enabled    = true
#   soft_delete_retention_days  = 90
#   enable_rbac_authorization = true   #  enables RBAC mode

#   access_policy {
#   tenant_id = data.azurerm_client_config.current.tenant_id
#   object_id = data.azurerm_client_config.current.object_id

#   key_permissions = [
#     "Get", "List", "Create", "Delete"
#   ]

#   secret_permissions = [
#     "Get", "List", "Set", "Delete"
#   ]

#   storage_permissions = [
#     "Get", "List"
#   ]
#    certificate_permissions = [
#   "Get",
#   "List",
#   "Create",
#   "Delete",
#   "Import",
#   "Update",
#   "ManageContacts",
#   "ManageIssuers",
#   "GetIssuers",
#   "ListIssuers",
#   "SetIssuers",
#   "DeleteIssuers"
# ]
# }
# }
# resource "azurerm_role_assignment" "kv_rbac_admin" {
#   scope                = azurerm_resource_group.this.id
#   role_definition_name = "User Access Administrator"
#   principal_id         = data.azurerm_client_config.current.object_id
# }

# resource "azurerm_role_assignment" "kv_admin" {
#   scope                = azurerm_key_vault.dev-test_kv.id
#   role_definition_name = "Key Vault Administrator"
#   principal_id         = data.azurerm_client_config.current.object_id
# }

# #import certificate for apim
# resource "azurerm_key_vault_certificate" "apim_cert" {
#   name         = "apim-cert"
#   key_vault_id = azurerm_key_vault.dev-test_kv.id

#   certificate {
#     contents = filebase64("${path.module}/certs/certificate.pfx")
#     password = "VMw@re@vRealize123"
#   }
# }
# #generate self signed certificate for appgw
# resource "azurerm_key_vault_certificate" "self_signed" {
#   name         = "appgw-cert"
#   key_vault_id = azurerm_key_vault.dev-test_kv.id

#   certificate_policy {
#     issuer_parameters {
#       name = "Self"
#     }
#     key_properties {
#       exportable = true
#       key_size   = 2048
#       key_type   = "RSA"
#       reuse_key  = true
#     }
#     secret_properties {
#       content_type = "application/x-pkcs12"
#     }
#     x509_certificate_properties {
#       subject            = "CN=dev-test.internal"
#       validity_in_months = 12
#       key_usage          = ["digitalSignature", "keyEncipherment"]
#     }
#   }
# }

#app gateway
# path to your wildcard pfx (local file). Replace before apply.
# variable "pfx_path" { default = "${path.module}/certs/dev-test-wildcard.pfx" }
# variable "pfx_password" { default = "CHANGE_ME_PFX_PASSWORD" }


# # Backend IPs (internal ingress/ILB or node IPs). Replace with your AKS ingress ILB IP(s) or service IPs
# variable "backend_auth_ips" { type = list(string) default = ["10.10.6.101"] }
# variable "backend_product_ips" { type = list(string) default = ["10.10.6.102"] }

# Required inbound for Azure infrastructure (AppGW v2)
# resource "azurerm_network_security_rule" "appgw_infra_inbound" {
#   name                        = "Allow-AppGW-Infra"
#   priority                    = 100
#   direction                   = "Inbound"
#   access                      = "Allow"
#   protocol                    = "Tcp"
#   source_port_range           = "*"
#   destination_port_ranges     = ["65200-65535"]
#   source_address_prefix       = "Internet"
#   destination_address_prefix  = "*"
#   resource_group_name         = azurerm_resource_group.this.name
#   network_security_group_name = azurerm_network_security_group.appgateway_nsg.name
# }

# # Allow internal clients (VNet) to talk to frontend ports 80/443
# resource "azurerm_network_security_rule" "appgw_clients" {
#   name                        = "Allow-AppGW-Clients"
#   priority                    = 110
#   direction                   = "Inbound"
#   access                      = "Allow"
#   protocol                    = "Tcp"
#   source_port_range           = "*"
#   source_address_prefix       = "VirtualNetwork"
#   destination_port_ranges     = ["80","443"]
#   destination_address_prefix  = "*"
#   resource_group_name         = azurerm_resource_group.this.name
#   network_security_group_name = azurerm_network_security_group.appgateway_nsg.name
# }

#############################
# Key Vault + import wildcard PFX
#############################
# resource "azurerm_key_vault" "kv" {
#   name                        = "${var.prefix}-kv-${substr(replace(uuid(), "-", ""),0,6)}"
#   location                    = azurerm_resource_group.this.location
#   resource_group_name         = azurerm_resource_group.this.name
#   tenant_id                   = data.azurerm_client_config.current.tenant_id
#   sku_name                    = "standard"

#   purge_protection_enabled    = true
#   soft_delete_retention_days  = 90

#   # For demo simplicity we allow Azure Services and not block networks
#   network_acls {
#     default_action = "Allow"
#     bypass         = "AzureServices"
#   }
#  }

data "azurerm_client_config" "current" {}

# # Import the PFX as a Key Vault certificate (reads local file)
# resource "azurerm_key_vault_certificate" "wildcard_cert" {
#   name         = "dev-test-wildcard"
#   key_vault_id = azurerm_key_vault.kv.id

#   certificate {
#     contents = filebase64(var.pfx_path)
#     password = var.pfx_password
#   }
# }

#############################
# User-assigned Managed Identity for AppGW
#############################
# resource "azurerm_user_assigned_identity" "appgw_uami" {
#   name                = "${var.prefix}-agw-uami"
#   location                    = azurerm_resource_group.this.location
#   resource_group_name         = azurerm_resource_group.this.name
# }
# resource "azurerm_role_assignment" "appgw_role_assignment" {
#    scope                = azurerm_application_gateway.appgw.id
#    role_definition_name = "Contributor"
#    principal_id         = data.azurerm_user_assigned_identity.ingress.principal_id
#  }
# resource "azurerm_role_assignment" "vnet_cole_Assignment" {
#    scope                = azurerm_virtual_network.this.id
#    role_definition_name = "Network Contributor"
#    principal_id         = data.azurerm_user_assigned_identity.ingress.principal_id
#  }
# resource "azurerm_role_assignment" "rg_role_assignment" {
#    scope                = azurerm_resource_group.this.id
#    role_definition_name = "Reader"
#    principal_id         = data.azurerm_user_assigned_identity.ingress.principal_id
#  }


# # Grant the managed identity access to Key Vault certificates/secrets (Access Policy model)
# resource "azurerm_key_vault_access_policy" "kv_appgw" {
#   key_vault_id = azurerm_key_vault.kv.id
#   tenant_id    = data.azurerm_client_config.current.tenant_id
#   object_id    = azurerm_user_assigned_identity.appgw_uami.principal_id

#   secret_permissions = ["Get", "List"]
#   certificate_permissions = ["Get", "List",]
# }

#############################
# Application Gateway (Internal) - v2 WAF or Standard
#############################
# resource "azurerm_public_ip" "noop" {
#   # placeholder if you need public ip; not used for internal-only. Kept for example if needed.
#   name                = "${var.prefix}-placeholder-pip"
#   resource_group_name = azurerm_resource_group.this.name
#   location            = azurerm_resource_group.this.location
#   allocation_method   = "Static"
#  # sku                 = "Standard"
#   tags = { demo = "true" }
#   #lifecycle { prevent_destroy = true } # do not create by default; used only if converting to public front-end
#   #count = 0
# }
#appgw with agic
# resource "azurerm_application_gateway" "appgw" {
#   name                = "${var.prefix}-appgw"
#   location            = azurerm_resource_group.this.location
#   resource_group_name = azurerm_resource_group.this.name

#   sku {
#     name     = "Standard_v2"
#     tier     = "Standard_v2"
#     capacity = 2
#   }

#   gateway_ip_configuration {
#     name      = "appgw-ipcfg"
#     subnet_id = azurerm_subnet.appgateway.id
#   }

#   frontend_ip_configuration {
#     name                 = "appgw-public-fe"
#     public_ip_address_id = azurerm_public_ip.noop.id
#   }

#   identity {
#     type         = "UserAssigned"
#     identity_ids = [azurerm_user_assigned_identity.appgw_uami.id]
#   }

#   # Minimal required blocks for AGIC
#   frontend_port {
#     name = "dummy-port"
#     port = 80
#   }

#   backend_address_pool {
#     name = "dummy-backend"
#   }

#   backend_http_settings {
#     name                  = "dummy-setting"
#     protocol              = "Http"
#     port                  = 80
#     cookie_based_affinity = "Disabled"
#     request_timeout       = 30
#   }

#   http_listener {
#     name                           = "dummy-listener"
#     frontend_ip_configuration_name = "appgw-public-fe"
#     frontend_port_name             = "dummy-port"
#     protocol                       = "Http"
#   }

#   request_routing_rule {
#     name                       = "dummy-rule"
#     rule_type                  = "Basic"
#     http_listener_name         = "dummy-listener"
#     backend_address_pool_name  = "dummy-backend"
#     backend_http_settings_name = "dummy-setting"
#     priority                   = 1
#   }
#   # used to prevent TF from managing the gateway.
#   lifecycle {
#      ignore_changes = [
#        tags,
#        backend_address_pool,
#        backend_http_settings,
#        http_listener,
#        probe,
#        request_routing_rule,
#      ]
#    }
# }


# output "key_vault_name" {
#   value = azurerm_key_vault.kv.name
# }


#enable rbac for aks ad

# output "appgw_public_ip" {
#   value = azurerm_application_gateway.appgw.frontend_ip_configuration[0].public_ip_address_id
# }
#assign contributor role to agic 
#az role assignment create --assignee 0a6edefe-47c8-4a12-86fb-6d8c70f7159e --role "Contributor" --scope /subscriptions/5f5cdb3f-97e1-430f-9a81-0fb60687767a/resourceGroups/rg-dev-network
module "service_principal" {
  source                 = "./modules/service_principal"
  service_principal_name = var.service_principal_name
  depends_on             = [azurerm_resource_group.this]
}

resource "azurerm_role_assignment" "rolespn" {
  scope                = "/subscriptions/${var.SUB_ID}"
  role_definition_name = "Contributor"
  principal_id         = module.service_principal.service_principal_object_id
  depends_on           = [module.service_principal]
}

module "keyvault" {
  source                      = "./modules/Keyvault"
  keyvault_name               = var.keyvault_name
  location                    = var.location
  resource_group_name         = var.resource_group_name
  service_principal_name      = var.service_principal_name
  service_principal_object_id = module.service_principal.service_principal_object_id
  service_principal_tenant_id = module.service_principal.service_principal_tenant_id
  depends_on                  = [module.service_principal]
}
#store sp secret client_secret in keyvault
resource "azurerm_key_vault_secret" "terraform_sp_secret" {
  name         = "terraform-sp-secret"#module.service_principal.service_principal_name
  value        = module.service_principal.client_secret
  key_vault_id = module.keyvault.keyvault_id
  depends_on   = [module.keyvault]
}

resource "azurerm_key_vault_secret" "ssh_private_key" {
  name         = "ssh-private-key"
  value        = module.aks.ssh_private_key
  key_vault_id = module.keyvault.keyvault_id
  depends_on   = [module.keyvault]
}

module "appgateway" {
  source              = "./modules/appgateway"
  location            = var.location
  resource_group_name = var.resource_group_name
  vnet_name           = var.vnet_name
  appgw_subnet_id     = module.vnet.appgw_subnet_ids
  depends_on          = [module.vnet.vnet_name]
}


module "aks" {
  source                 = "./modules/aks"
  location               = var.location
  aks_name               = var.aks_name
  resource_group_name    = var.resource_group_name
  kubernetes_version     = var.kubernetes_version
  service_principal_name = var.service_principal_name
  client_id              = module.service_principal.client_id
  client_secret          = module.service_principal.client_secret
  node_pool_name         = var.node_pool_name
  nodepoolsubnet         = module.vnet.aks_subnet_ids
  depends_on = [
    azurerm_resource_group.this,
    module.service_principal,
    module.keyvault,
    azurerm_key_vault_secret.terraform_sp_secret
  ]
}

module "vnet" {
  source                   = "./modules/vnet"
  vnet_name                = var.vnet_name
  location                 = var.location
  resource_group_name      = var.resource_group_name
  subnet_app_prefix        = var.subnet_app_prefix
  subnet_appgateway_prefix = var.subnet_appgateway_prefix
  subnet_db_prefix         = var.subnet_db_prefix
  subnet_jumpserver_prefix = var.subnet_jumpserver_prefix
  subnet_web_prefix        = var.subnet_web_prefix
  address_prefixes         = var.address_prefixes
  vnet_address_space       = var.vnet_address_space

  depends_on = [
    azurerm_resource_group.this
  ]
}

module "keyvault" {
  source                      = "./modules/Keyvault"
  keyvault_name               = var.keyvault_name
  location                    = var.location
  resource_group_name         = var.resource_group_name
  service_principal_name      = var.service_principal_name
  service_principal_object_id = module.service_principal.service_principal_object_id
  service_principal_tenant_id = module.service_principal.service_principal_tenant_id

  depends_on = [
    module.service_principal
  ]
}

resource "local_file" "foo" {
  content    = module.aks.kube_config1
  filename   = "./kubeconfig"
  depends_on = [module.aks]
}