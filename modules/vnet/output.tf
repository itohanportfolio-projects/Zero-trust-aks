output "vnet_id" {
    value = azurerm_virtual_network.this.id
}

output "aks_subnet_ids" {
    value = azurerm_subnet.app.id
}

output "appgw_subnet_ids" {
    value = azurerm_subnet.appgateway.id
}

output "vnet_name" {
  description = "The name of the Virtual Network"
  value       = azurerm_virtual_network.this.name
}
