# =============================
# Azure Container Apps Module Outputs
# =============================

output "container_app_environment_id" {
  description = "The ID of the Container Apps Environment"
  value       = azurerm_container_app_environment.this.id
}

output "container_app_environment_name" {
  description = "The name of the Container Apps Environment"
  value       = azurerm_container_app_environment.this.name
}

output "container_app_environment_default_domain" {
  description = "The default domain of the Container Apps Environment"
  value       = azurerm_container_app_environment.this.default_domain
}

output "container_app_environment_static_ip_address" {
  description = "The static IP address of the Container Apps Environment"
  value       = azurerm_container_app_environment.this.static_ip_address
}

output "log_analytics_workspace_id" {
  description = "The ID of the Log Analytics Workspace"
  value       = azurerm_log_analytics_workspace.container_apps.id
}

output "application_insights_id" {
  description = "The ID of the Application Insights instance"
  value       = azurerm_application_insights.container_apps.id
}

output "application_insights_instrumentation_key" {
  description = "The instrumentation key for Application Insights"
  value       = azurerm_application_insights.container_apps.instrumentation_key
  sensitive   = true
}

output "application_insights_connection_string" {
  description = "The connection string for Application Insights"
  value       = azurerm_application_insights.container_apps.connection_string
  sensitive   = true
}

output "managed_identity_id" {
  description = "The ID of the User-Assigned Managed Identity"
  value       = azurerm_user_assigned_identity.container_apps.id
}

output "managed_identity_principal_id" {
  description = "The Principal ID of the User-Assigned Managed Identity"
  value       = azurerm_user_assigned_identity.container_apps.principal_id
}

output "managed_identity_client_id" {
  description = "The Client ID of the User-Assigned Managed Identity"
  value       = azurerm_user_assigned_identity.container_apps.client_id
}

output "container_app_ids" {
  description = "Map of Container App IDs"
  value = {
    for k, v in azurerm_container_app.apps : k => v.id
  }
}

output "container_app_urls" {
  description = "Map of Container App URLs"
  value = {
    for k, v in azurerm_container_app.apps : k => v.latest_revision_fqdn
  }
}

output "private_dns_zone_id" {
  description = "The ID of the Private DNS Zone (if created)"
  value       = var.enable_internal_load_balancer && var.private_dns_zone_name != null ? azurerm_private_dns_zone.container_apps[0].id : null
}

output "private_dns_zone_name" {
  description = "The name of the Private DNS Zone (if created)"
  value       = var.enable_internal_load_balancer && var.private_dns_zone_name != null ? azurerm_private_dns_zone.container_apps[0].name : null
}

