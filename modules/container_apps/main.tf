# =============================
# Azure Container Apps Module
# Production-ready with Zero Trust Security Implementation
# =============================

# Get current client configuration
data "azurerm_client_config" "current" {}

# Log Analytics Workspace for Container Apps monitoring
resource "azurerm_log_analytics_workspace" "container_apps" {
  name                = "${var.container_app_environment_name}-law"
  location            = var.location
  resource_group_name = var.resource_group_name
  sku                 = "PerGB2018"
  retention_in_days   = var.log_analytics_retention_days
  
  tags = merge(var.tags, {
    "Purpose" = "ContainerAppsMonitoring"
  })

  lifecycle {
    ignore_changes = [tags]
  }
}

# Container Apps Environment (Private VNet integration for Zero Trust)
resource "azurerm_container_app_environment" "this" {
  name                       = var.container_app_environment_name
  location                   = var.location
  resource_group_name        = var.resource_group_name
  log_analytics_workspace_id = azurerm_log_analytics_workspace.container_apps.id

  # Zero Trust: Infrastructure subnet for Container Apps Environment
  infrastructure_subnet_id = var.infrastructure_subnet_id

  # Zero Trust: Disable public network access
  internal_load_balancer_enabled = var.enable_internal_load_balancer

  # Zero Trust: Dapr configuration for secure service-to-service communication
  dapr_application_insights_connection_string = azurerm_application_insights.container_apps.connection_string

  # Workload Profile configuration (for production workloads)
  dynamic "workload_profile" {
    for_each = var.workload_profiles
    content {
      name                  = workload_profile.value.name
      workload_profile_type = workload_profile.value.type
      minimum_count         = workload_profile.value.minimum_count
      maximum_count         = workload_profile.value.maximum_count
    }
  }

  tags = var.tags

  lifecycle {
    ignore_changes = [tags]
  }
}

# Application Insights for monitoring and security analytics
resource "azurerm_application_insights" "container_apps" {
  name                = "${var.container_app_environment_name}-appinsights"
  location            = var.location
  resource_group_name = var.resource_group_name
  application_type    = "web"
  workspace_id        = azurerm_log_analytics_workspace.container_apps.id

  retention_in_days = var.app_insights_retention_days

  tags = var.tags

  lifecycle {
    ignore_changes = [tags]
  }
}

# User-Assigned Managed Identity for Container Apps
resource "azurerm_user_assigned_identity" "container_apps" {
  name                = "${var.container_app_environment_name}-uami"
  location            = var.location
  resource_group_name = var.resource_group_name

  tags = var.tags

  lifecycle {
    ignore_changes = [tags]
  }
}

# Key Vault Access Policy for Managed Identity (Zero Trust: least privilege)
resource "azurerm_key_vault_access_policy" "container_apps" {
  count        = var.enable_key_vault_integration ? 1 : 0
  key_vault_id = var.key_vault_id
  tenant_id    = data.azurerm_client_config.current.tenant_id
  object_id    = azurerm_user_assigned_identity.container_apps.principal_id

  secret_permissions = var.key_vault_secret_permissions
  key_permissions    = var.key_vault_key_permissions
}

# Role assignment for Container Apps Managed Identity
resource "azurerm_role_assignment" "container_apps_acr_pull" {
  count                = var.enable_acr_pull ? 1 : 0
  scope                = var.container_registry_id
  role_definition_name = "AcrPull"
  principal_id         = azurerm_user_assigned_identity.container_apps.principal_id
}

# Container Apps (one per application)
resource "azurerm_container_app" "apps" {
  for_each = var.container_apps

  name                         = each.value.name
  container_app_environment_id = azurerm_container_app_environment.this.id
  resource_group_name          = var.resource_group_name
  revision_mode                = each.value.revision_mode
  workload_profile_name        = lookup(each.value, "workload_profile_name", null)

  # Zero Trust: Managed Identity
  identity {
    type         = "UserAssigned"
    identity_ids = [azurerm_user_assigned_identity.container_apps.id]
  }

  # Container configuration
  template {
    # Zero Trust: Minimum number of replicas for high availability
    min_replicas = lookup(each.value, "min_replicas", var.default_min_replicas)
    max_replicas = lookup(each.value, "max_replicas", var.default_max_replicas)

    # Container definition
    container {
      name   = each.value.container_name
      image  = each.value.image
      cpu    = lookup(each.value, "cpu", var.default_cpu)
      memory = lookup(each.value, "memory", var.default_memory)

      # Zero Trust: Environment variables from Key Vault
      dynamic "env" {
        for_each = lookup(each.value, "env", [])
        content {
          name  = env.value.name
          value = env.value.value
        }
      }

      # Zero Trust: Secrets from Key Vault (referenced, not stored)
      dynamic "env" {
        for_each = lookup(each.value, "key_vault_secrets", [])
        content {
          name        = env.value.name
          secret_name = env.value.secret_name
        }
      }

      # Zero Trust: Liveness and readiness probes
      dynamic "liveness_probe" {
        for_each = lookup(each.value, "liveness_probe", null) != null ? [each.value.liveness_probe] : []
        content {
          transport = lookup(liveness_probe.value, "transport", "HTTP")
          path      = lookup(liveness_probe.value, "path", "/health")
          port      = lookup(liveness_probe.value, "port", each.value.target_port)
          initial_delay = lookup(liveness_probe.value, "initial_delay_seconds", 10)
          interval_seconds = lookup(liveness_probe.value, "interval_seconds", 30)
        }
      }

      dynamic "readiness_probe" {
        for_each = lookup(each.value, "readiness_probe", null) != null ? [each.value.readiness_probe] : []
        content {
          transport = lookup(readiness_probe.value, "transport", "HTTP")
          path      = lookup(readiness_probe.value, "path", "/ready")
          port      = lookup(readiness_probe.value, "port", each.value.target_port)
          initial_delay = lookup(readiness_probe.value, "initial_delay_seconds", 5)
          interval_seconds = lookup(readiness_probe.value, "interval_seconds", 10)
        }
      }
    }

    # Zero Trust: Dapr configuration for secure service-to-service communication
    dynamic "dapr" {
      for_each = lookup(each.value, "enable_dapr", false) ? [1] : []
      content {
        app_id       = each.value.name
        app_port     = each.value.target_port
        app_protocol = lookup(each.value, "dapr_protocol", "http")
      }
    }

    # Zero Trust: Volume mounts (for secrets, configs)
    dynamic "volume" {
      for_each = lookup(each.value, "volume_mounts", [])
      content {
        name         = volume.value.name
        storage_type = lookup(volume.value, "storage_type", "AzureFile")
        storage_name = volume.value.storage_name
      }
    }
  }

  # Zero Trust: Ingress configuration (HTTPS only, internal if enabled)
  ingress {
    external_enabled = var.enable_internal_load_balancer ? false : lookup(each.value, "external_enabled", true)
    target_port      = each.value.target_port
    exposed_port     = lookup(each.value, "exposed_port", 443)
    transport        = "http"

    # Zero Trust: Traffic weight configuration
    traffic_weight {
      percentage      = 100
      latest_revision = true
    }

    # Zero Trust: Custom domain and certificate
    dynamic "custom_domain" {
      for_each = lookup(each.value, "custom_domain", null) != null ? [each.value.custom_domain] : []
      content {
        name          = custom_domain.value.name
        certificate_id = custom_domain.value.certificate_id
      }
    }
  }

  # Zero Trust: Registry configuration (ACR)
  dynamic "registry" {
    for_each = var.enable_acr_pull && var.container_registry_id != null ? [1] : []
    content {
      server   = var.container_registry_login_server
      identity = azurerm_user_assigned_identity.container_apps.id
    }
  }

  tags = merge(var.tags, lookup(each.value, "tags", {}))

  lifecycle {
    ignore_changes = [tags]
  }

  depends_on = [
    azurerm_container_app_environment.this,
    azurerm_user_assigned_identity.container_apps
  ]
}

# Private DNS Zone for Container Apps (Zero Trust: internal name resolution)
resource "azurerm_private_dns_zone" "container_apps" {
  count               = var.enable_internal_load_balancer && var.private_dns_zone_name != null ? 1 : 0
  name                = var.private_dns_zone_name
  resource_group_name = var.resource_group_name

  tags = var.tags

  lifecycle {
    ignore_changes = [tags]
  }
}

# Private DNS Zone Virtual Network Link
resource "azurerm_private_dns_zone_virtual_network_link" "container_apps" {
  count                 = var.enable_internal_load_balancer && var.private_dns_zone_name != null ? 1 : 0
  name                  = "${var.container_app_environment_name}-dns-link"
  resource_group_name   = var.resource_group_name
  private_dns_zone_name = azurerm_private_dns_zone.container_apps[0].name
  virtual_network_id    = var.virtual_network_id
  registration_enabled  = false

  tags = var.tags

  lifecycle {
    ignore_changes = [tags]
  }
}

# Private DNS A Record for Container Apps Environment
resource "azurerm_private_dns_a_record" "container_apps" {
  count               = var.enable_internal_load_balancer && var.private_dns_zone_name != null ? 1 : 0
  name                = var.container_app_environment_name
  zone_name           = azurerm_private_dns_zone.container_apps[0].name
  resource_group_name = var.resource_group_name
  ttl                 = 300
  records              = [azurerm_container_app_environment.this.static_ip_address]

  tags = var.tags

  lifecycle {
    ignore_changes = [tags]
  }
}

# Diagnostic Settings for Container Apps Environment (Zero Trust: audit logging)
resource "azurerm_monitor_diagnostic_setting" "container_apps_env" {
  count                      = var.enable_diagnostic_settings ? 1 : 0
  name                       = "${var.container_app_environment_name}-diag"
  target_resource_id         = azurerm_container_app_environment.this.id
  log_analytics_workspace_id = azurerm_log_analytics_workspace.container_apps.id

  enabled_log {
    category = "ContainerAppConsoleLogs"
  }

  enabled_log {
    category = "ContainerAppSystemLogs"
  }
}

# Network Security Group Rules (if custom rules are needed)
resource "azurerm_network_security_rule" "container_apps" {
  for_each = var.additional_nsg_rules

  name                        = each.value.name
  priority                    = each.value.priority
  direction                   = each.value.direction
  access                      = each.value.access
  protocol                    = each.value.protocol
  source_port_range           = lookup(each.value, "source_port_range", "*")
  destination_port_range      = lookup(each.value, "destination_port_range", "*")
  source_address_prefix       = lookup(each.value, "source_address_prefix", "*")
  destination_address_prefix  = lookup(each.value, "destination_address_prefix", "*")
  resource_group_name         = var.resource_group_name
  network_security_group_name = var.network_security_group_name
}

