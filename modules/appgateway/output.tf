output "appgw_id" {
  value = azurerm_application_gateway.appgw.id
}

output "appgw_name" {
  value = azurerm_application_gateway.appgw.name
}
output "agic_uami_client_id" {
  description = "The client ID of the AGIC UAMI"
  value       = azurerm_user_assigned_identity.appgw_uami.client_id
}

output "agic_uami_principal_id" {
  description = "The principal ID of the AGIC UAMI"
  value       = azurerm_user_assigned_identity.appgw_uami.principal_id
}