# =============================
# File: environments/dev/terraform.tfvars
# =============================

variable "resource_group_name" {
  type = string
}

variable "location" {
  type    = string
  default = "West Europe"
}
variable "vnet_address_space" {
  type = string
}

variable "subnet_web_prefix" {
  type = string
}

variable "subnet_db_prefix" {
  type = string
}

variable "tags" {
  type = map(string)
  default = {
    environment = "dev"
    project     = "dev-test-dev"
  }
}

variable "k8s_context_name" {
  type    = string
  default = "aks-dev"
}

variable "address_prefixes" {
  type = string
}
variable "subnet_app_prefix" {
  type = string
}
variable "subnet_jumpserver_prefix" {
  type = string
}
variable "subnet_appgateway_prefix" {
  type = string
}
variable "subnet_apim_prefix" {
  type = string
}
variable "prefix" {
  default = "dev-test"
}
variable "appgw_private_ip" { default = "10.10.4.10" }

variable "aks_enable_rbac" {
  description = "(Optional) Is Role Based Access Control based on Azure AD enabled?"
  type        = bool
  default     = true
}

variable "SUB_ID" {
  type    = string
  default = "5f5cdb3f-97e1-430f-9a81-0fb60687767a"
}

# variable "rgname" {
#   type = string
# }

variable "storage_account_name" {
  type = string
}

variable "container_name" {
  type = string
}

variable "key_name" {
  type = string
}

variable "service_principal_name" {
  type = string
}

variable "node_pool_name" {
  type = string
}

variable "aks_name" {
  type        = string
  description = "The name of the AKS cluster"
}

variable "keyvault_name" {
  type = string
}

variable "kubernetes_version" {
  type    = string
  default = ""
}

variable "vnet_name" {
  type        = string
  description = "The name of the virtual network"
}

variable "virtual_network_address_prefix" {
  type        = string
  description = "VNET address prefix."
}

variable "aks_subnets_cidr" {
  type    = string
  default = ""
}

variable "aks_subnet_names" {
  type    = string
  default = ""
}
variable "client_id" {

}
variable "tenant_id" {

}
variable "client_secret" {

}

# =============================
# Azure Container Apps Variables
# =============================

variable "subnet_container_apps_prefix" {
  description = "CIDR prefix for Container Apps subnet"
  type        = string
  default     = "10.10.8.0/24"
}

variable "container_app_environment_name" {
  description = "The name of the Container Apps Environment"
  type        = string
  default     = null
}

variable "enable_container_apps_internal_lb" {
  description = "Enable internal load balancer for Container Apps (zero trust - no public access)"
  type        = bool
  default     = true
}

variable "container_apps_private_dns_zone_name" {
  description = "Private DNS zone name for Container Apps internal name resolution"
  type        = string
  default     = "container-apps.internal"
}

variable "container_apps_log_analytics_retention_days" {
  description = "Retention period for Container Apps Log Analytics in days"
  type        = number
  default     = 90
}

variable "container_apps_app_insights_retention_days" {
  description = "Retention period for Container Apps Application Insights in days"
  type        = number
  default     = 90
}

variable "container_apps_enable_diagnostic_settings" {
  description = "Enable diagnostic settings for Container Apps monitoring and audit"
  type        = bool
  default     = true
}

variable "container_apps_enable_key_vault_integration" {
  description = "Enable Key Vault integration for Container Apps secrets management"
  type        = bool
  default     = true
}

variable "container_apps_enable_acr_pull" {
  description = "Enable Azure Container Registry pull access for Container Apps"
  type        = bool
  default     = true
}

variable "container_apps_workload_profiles" {
  description = "Workload profiles for Container Apps Environment"
  type = list(object({
    name          = string
    type          = string
    minimum_count = number
    maximum_count = number
  }))
  default = [
    {
      name          = "Consumption"
      type          = "Consumption"
      minimum_count = 0
      maximum_count = 10
    }
  ]
}

variable "container_apps" {
  description = "Map of container apps to deploy in Container Apps Environment"
  type = map(object({
    name                = string
    container_name      = string
    image               = string
    target_port         = number
    revision_mode       = string
    workload_profile_name = optional(string)
    min_replicas        = optional(number)
    max_replicas        = optional(number)
    cpu                 = optional(string)
    memory              = optional(string)
    external_enabled    = optional(bool)
    exposed_port        = optional(number)
    custom_domain = optional(object({
      name           = string
      certificate_id = string
      binding_type   = optional(string)
    }))
    env = optional(list(object({
      name  = string
      value = string
    })), [])
    key_vault_secrets = optional(list(object({
      name        = string
      secret_name = string
    })), [])
    liveness_probe = optional(object({
      transport             = optional(string)
      path                  = optional(string)
      port                  = optional(number)
      initial_delay_seconds = optional(number)
      interval_seconds      = optional(number)
      timeout_seconds       = optional(number)
      failure_threshold     = optional(number)
    }))
    readiness_probe = optional(object({
      transport             = optional(string)
      path                  = optional(string)
      port                  = optional(number)
      initial_delay_seconds = optional(number)
      interval_seconds      = optional(number)
      timeout_seconds       = optional(number)
      failure_threshold     = optional(number)
    }))
    enable_dapr    = optional(bool, false)
    dapr_protocol  = optional(string, "http")
    volume_mounts = optional(list(object({
      name         = string
      storage_type = optional(string)
      storage_name = string
    })), [])
    tags = optional(map(string), {})
  }))
  default = {}
}

variable "container_apps_additional_nsg_rules" {
  description = "Additional Network Security Group rules for Container Apps subnet"
  type = map(object({
    name                       = string
    priority                   = number
    direction                  = string
    access                     = string
    protocol                   = string
    source_port_range          = optional(string)
    destination_port_range     = optional(string)
    source_address_prefix      = optional(string)
    destination_address_prefix = optional(string)
  }))
  default = {}
}

# =============================
# Cost Estimation Variables
# =============================

variable "enable_cost_estimation" {
  description = "Enable cost estimation output"
  type        = bool
  default     = true
}