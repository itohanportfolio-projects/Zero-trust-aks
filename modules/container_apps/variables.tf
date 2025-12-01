# =============================
# Azure Container Apps Module Variables
# =============================

variable "resource_group_name" {
  description = "The name of the resource group where resources will be created"
  type        = string
}

variable "location" {
  description = "The Azure region where resources will be created"
  type        = string
}

variable "container_app_environment_name" {
  description = "The name of the Container Apps Environment"
  type        = string
}

variable "infrastructure_subnet_id" {
  description = "The subnet ID for Container Apps Environment infrastructure (required for VNet integration)"
  type        = string
}

variable "virtual_network_id" {
  description = "The Virtual Network ID for DNS zone linking"
  type        = string
}

variable "enable_internal_load_balancer" {
  description = "Enable internal load balancer for zero trust (no public access)"
  type        = bool
  default     = true
}

variable "tags" {
  description = "A map of tags to assign to resources"
  type        = map(string)
  default     = {}
}

# Log Analytics Configuration
variable "log_analytics_retention_days" {
  description = "The retention period for logs in days"
  type        = number
  default     = 30
}

variable "app_insights_retention_days" {
  description = "The retention period for Application Insights data in days"
  type        = number
  default     = 90
}

# Workload Profiles
variable "workload_profiles" {
  description = "List of workload profiles for the Container Apps Environment"
  type = list(object({
    name          = string
    type          = string
    minimum_count = number
    maximum_count = number
  }))
  default = []
}

# Key Vault Integration
variable "enable_key_vault_integration" {
  description = "Enable Key Vault integration for secrets management"
  type        = bool
  default     = true
}

variable "key_vault_id" {
  description = "The Key Vault ID for secrets integration"
  type        = string
  default     = null
}

variable "key_vault_secret_permissions" {
  description = "List of secret permissions for the managed identity"
  type        = list(string)
  default     = ["Get", "List"]
}

variable "key_vault_key_permissions" {
  description = "List of key permissions for the managed identity"
  type        = list(string)
  default     = ["Get", "List"]
}

# Container Registry Configuration
variable "enable_acr_pull" {
  description = "Enable Azure Container Registry pull access"
  type        = bool
  default     = true
}

variable "container_registry_id" {
  description = "The Azure Container Registry ID"
  type        = string
  default     = null
}

variable "container_registry_login_server" {
  description = "The Azure Container Registry login server URL"
  type        = string
  default     = null
}

# Default Container Configuration
variable "default_min_replicas" {
  description = "Default minimum number of replicas for container apps"
  type        = number
  default     = 1
}

variable "default_max_replicas" {
  description = "Default maximum number of replicas for container apps"
  type        = number
  default     = 10
}

variable "default_cpu" {
  description = "Default CPU allocation for containers (e.g., '0.5', '1.0', '2.0')"
  type        = string
  default     = "0.5"
}

variable "default_memory" {
  description = "Default memory allocation for containers (e.g., '1Gi', '2Gi')"
  type        = string
  default     = "1Gi"
}

# Container Apps Configuration
variable "container_apps" {
  description = "Map of container apps to deploy"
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

# Private DNS Configuration
variable "private_dns_zone_name" {
  description = "Private DNS zone name for internal name resolution"
  type        = string
  default     = null
}

# Network Security Group
variable "network_security_group_name" {
  description = "Network Security Group name for additional rules"
  type        = string
  default     = null
}

variable "additional_nsg_rules" {
  description = "Additional Network Security Group rules"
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

# Diagnostic Settings
variable "enable_diagnostic_settings" {
  description = "Enable diagnostic settings for monitoring and audit"
  type        = bool
  default     = true
}

