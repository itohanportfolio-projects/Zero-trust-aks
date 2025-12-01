# # =============================
# # Terraform Cost Estimator Module
# # Calculates estimated monthly and annual costs for Azure infrastructure
# # =============================

# # Azure Pricing (West Europe, 2024)
# # These prices should be updated periodically based on Azure pricing changes

# locals {
#   # Azure Pricing Constants (West Europe, USD)
#   pricing = {
#     # AKS Pricing
#     aks_control_plane_free     = 0
#     aks_control_plane_standard = 0.10   # per hour
#     vm_standard_d2s_v4         = 0.092  # per hour
#     vm_standard_b2s            = 0.10   # per hour (jump server)
#     premium_ssd_per_gb         = 0.10   # per GB per month
    
#     # Container Apps Pricing (Consumption)
#     container_apps_vcpu_per_second     = 0.000012
#     container_apps_memory_per_gb_second = 0.0000015
#     container_apps_requests_per_request = 0.0000004
#     container_apps_free_requests        = 2000000  # 2M requests free per month
    
#     # Application Gateway Pricing
#     app_gateway_v2_per_hour = 0.024  # per hour
#     public_ip_static_per_hour = 0.005  # per hour
    
#     # Storage Pricing
#     storage_account_lrs_per_gb = 0.018  # per GB per month
#     acr_basic_per_month        = 5      # per month
    
#     # Key Vault Pricing
#     key_vault_standard_per_month = 0.03  # per month
    
#     # DNS Pricing
#     private_dns_zone_per_month = 0.18  # per month
#     public_dns_zone_per_month  = 0.50  # per month
    
#     # Monitoring Pricing
#     log_analytics_per_gb = 2.76      # per GB ingested
#     app_insights_free_gb = 5         # free GB per month
#     app_insights_per_gb  = 2.50      # per GB after free tier
    
#     # Load Balancer Pricing
#     standard_load_balancer_per_month = 0.025  # per hour = ~$18/month
    
#     # Data Transfer
#     data_transfer_first_5gb = 0     # free
#     data_transfer_per_gb    = 0.087 # per GB after 5GB
#   }
  
#   # Calculate hours in a month (average)
#   hours_per_month = 730
#   days_per_month  = 30.42
  
#   # AKS Costs
#   aks_control_plane_cost = var.aks_sku_tier == "Standard" ? local.pricing.aks_control_plane_standard * local.hours_per_month : local.pricing.aks_control_plane_free
  
#   # Calculate AKS node costs based on average node count
#   aks_node_cost_per_month = var.aks_node_count_avg * local.pricing.vm_standard_d2s_v4 * local.hours_per_month
  
#   # AKS OS disk costs
#   aks_os_disk_cost = var.aks_node_count_avg * var.aks_os_disk_size_gb * local.pricing.premium_ssd_per_gb
  
#   # Total AKS compute cost
#   aks_total_compute = local.aks_control_plane_cost + local.aks_node_cost_per_month + local.aks_os_disk_cost
  
#   # Container Apps Costs - Calculate per app, then sum
#   container_apps_costs = {
#     for app_name, app_config in var.container_apps_config : app_name => {
#       avg_replicas = (app_config.min_replicas + app_config.max_replicas) / 2
#       vcpu_cost = app_config.vcpu * ((app_config.min_replicas + app_config.max_replicas) / 2) * local.pricing.container_apps_vcpu_per_second * (local.hours_per_month * 3600)
#       memory_cost = app_config.memory_gb * ((app_config.min_replicas + app_config.max_replicas) / 2) * local.pricing.container_apps_memory_per_gb_second * (local.hours_per_month * 3600)
#       requests_cost = app_config.monthly_requests > local.pricing.container_apps_free_requests ? (app_config.monthly_requests - local.pricing.container_apps_free_requests) * local.pricing.container_apps_requests_per_request : 0
#       total_cost = (app_config.vcpu * ((app_config.min_replicas + app_config.max_replicas) / 2) * local.pricing.container_apps_vcpu_per_second * (local.hours_per_month * 3600)) + (app_config.memory_gb * ((app_config.min_replicas + app_config.max_replicas) / 2) * local.pricing.container_apps_memory_per_gb_second * (local.hours_per_month * 3600)) + (app_config.monthly_requests > local.pricing.container_apps_free_requests ? (app_config.monthly_requests - local.pricing.container_apps_free_requests) * local.pricing.container_apps_requests_per_request : 0)
#     }
#   }
  
#   # Total Container Apps cost
#   container_apps_total = sum([for app in local.container_apps_costs : app.total_cost])
  
#   # Application Gateway Costs
#   app_gateway_cost = var.enable_app_gateway ? local.pricing.app_gateway_v2_per_hour * local.hours_per_month : 0
  
#   # Public IP Cost
#   public_ip_cost = var.enable_app_gateway ? local.pricing.public_ip_static_per_hour * local.hours_per_month : 0
  
#   # Load Balancer Cost (if using Standard SKU)
#   load_balancer_cost = var.aks_load_balancer_sku == "Standard" ? local.pricing.standard_load_balancer_per_month * local.hours_per_month : 0
  
#   # Storage Costs
#   storage_account_cost = var.storage_account_size_gb * local.pricing.storage_account_lrs_per_gb
  
#   acr_cost = var.enable_acr ? local.pricing.acr_basic_per_month : 0
  
#   # Key Vault Cost
#   key_vault_cost = var.enable_key_vault ? local.pricing.key_vault_standard_per_month : 0
  
#   # DNS Costs
#   private_dns_cost = var.enable_private_dns ? local.pricing.private_dns_zone_per_month : 0
  
#   public_dns_cost = var.enable_public_dns ? local.pricing.public_dns_zone_per_month : 0
  
#   # Monitoring Costs (estimated)
#   log_analytics_cost = var.log_analytics_ingestion_gb * local.pricing.log_analytics_per_gb
  
#   app_insights_cost = var.app_insights_ingestion_gb > local.pricing.app_insights_free_gb ? (var.app_insights_ingestion_gb - local.pricing.app_insights_free_gb) * local.pricing.app_insights_per_gb : 0
  
#   # Jump Server Cost
#   jump_server_cost = var.enable_jump_server ? local.pricing.vm_standard_b2s * local.hours_per_month : 0
  
#   # Data Transfer Cost (estimated)
#   data_transfer_cost = var.data_transfer_gb > 5 ? (var.data_transfer_gb - 5) * local.pricing.data_transfer_per_gb : 0
  
#   # Compute total costs by category
#   compute_costs = {
#     aks            = var.deployment_type == "aks" || var.deployment_type == "hybrid" ? local.aks_total_compute : 0
#     container_apps = var.deployment_type == "container_apps" || var.deployment_type == "hybrid" ? local.container_apps_total : 0
#     jump_server    = local.jump_server_cost
#   }
  
#   networking_costs = {
#     app_gateway   = local.app_gateway_cost
#     public_ip     = local.public_ip_cost
#     load_balancer = local.load_balancer_cost
#     data_transfer = local.data_transfer_cost
#     private_dns   = local.private_dns_cost
#     public_dns    = local.public_dns_cost
#   }
  
#   storage_costs = {
#     storage_account = local.storage_account_cost
#     acr             = local.acr_cost
#     aks_os_disks    = var.deployment_type == "aks" || var.deployment_type == "hybrid" ? local.aks_os_disk_cost : 0
#   }
  
#   monitoring_costs = {
#     log_analytics = local.log_analytics_cost
#     app_insights  = local.app_insights_cost
#   }
  
#   security_costs = {
#     key_vault = local.key_vault_cost
#   }
  
#   # Total monthly cost
#   total_monthly_cost = sum([
#     sum([for cost in local.compute_costs : cost]),
#     sum([for cost in local.networking_costs : cost]),
#     sum([for cost in local.storage_costs : cost]),
#     sum([for cost in local.monitoring_costs : cost]),
#     sum([for cost in local.security_costs : cost])
#   ])
  
#   # Annual cost
#   total_annual_cost = local.total_monthly_cost * 12
# }

# # Output cost estimates
# output "cost_estimate" {
#   description = "Detailed cost estimate breakdown"
#   value = {
#     summary = {
#       deployment_type    = var.deployment_type
#       total_monthly_usd  = round(local.total_monthly_cost, 2)
#       total_annual_usd   = round(local.total_annual_cost, 2)
#       currency           = "USD"
#       region             = var.azure_region
#       pricing_date       = "2024"
#     }
    
#     compute = {
#       aks = {
#         control_plane = round(local.aks_control_plane_cost, 2)
#         nodes         = round(local.aks_node_cost_per_month, 2)
#         os_disks      = round(local.aks_os_disk_cost, 2)
#         total         = round(local.aks_total_compute, 2)
#         enabled       = var.deployment_type == "aks" || var.deployment_type == "hybrid"
#       }
#       container_apps = {
#         total    = round(local.container_apps_total, 2)
#         per_app  = local.container_apps_costs
#         enabled  = var.deployment_type == "container_apps" || var.deployment_type == "hybrid"
#       }
#       jump_server = {
#         cost    = round(local.jump_server_cost, 2)
#         enabled = var.enable_jump_server
#       }
#       total = round(sum([for cost in local.compute_costs : cost]), 2)
#     }
    
#     networking = {
#       app_gateway   = round(local.app_gateway_cost, 2)
#       public_ip     = round(local.public_ip_cost, 2)
#       load_balancer = round(local.load_balancer_cost, 2)
#       data_transfer = round(local.data_transfer_cost, 2)
#       private_dns   = round(local.private_dns_cost, 2)
#       public_dns    = round(local.public_dns_cost, 2)
#       total         = round(sum([for cost in local.networking_costs : cost]), 2)
#     }
    
#     storage = {
#       storage_account = round(local.storage_account_cost, 2)
#       acr             = round(local.acr_cost, 2)
#       aks_os_disks    = round(var.deployment_type == "aks" || var.deployment_type == "hybrid" ? local.aks_os_disk_cost : 0, 2)
#       total           = round(sum([for cost in local.storage_costs : cost]), 2)
#     }
    
#     monitoring = {
#       log_analytics = round(local.log_analytics_cost, 2)
#       app_insights  = round(local.app_insights_cost, 2)
#       total         = round(sum([for cost in local.monitoring_costs : cost]), 2)
#     }
    
#     security = {
#       key_vault = round(local.key_vault_cost, 2)
#       total     = round(sum([for cost in local.security_costs : cost]), 2)
#     }
    
#     by_category = {
#       compute    = round(sum([for cost in local.compute_costs : cost]), 2)
#       networking = round(sum([for cost in local.networking_costs : cost]), 2)
#       storage    = round(sum([for cost in local.storage_costs : cost]), 2)
#       monitoring = round(sum([for cost in local.monitoring_costs : cost]), 2)
#       security   = round(sum([for cost in local.security_costs : cost]), 2)
#     }
#   }
# }

# # Output formatted cost summary
# output "cost_summary" {
#   description = "Formatted cost summary for display"
#   value = <<-EOT
# ============================================
# Infrastructure Cost Estimate
# ============================================
# Deployment Type: ${upper(var.deployment_type)}
# Region: ${var.azure_region}

# Monthly Costs:
# --------------
# Compute:        $${round(sum([for cost in local.compute_costs : cost]), 2)}
# Networking:     $${round(sum([for cost in local.networking_costs : cost]), 2)}
# Storage:        $${round(sum([for cost in local.storage_costs : cost]), 2)}
# Monitoring:     $${round(sum([for cost in local.monitoring_costs : cost]), 2)}
# Security:       $${round(sum([for cost in local.security_costs : cost]), 2)}
# ──────────────────────────────────────────
# Total Monthly:  $${round(local.total_monthly_cost, 2)}
# Total Annual:   $${round(local.total_annual_cost, 2)}

# ============================================
# Note: Prices are estimates based on West
# Europe region pricing (2024). Actual costs
# may vary based on usage and region.
# ============================================
# EOT
# }
