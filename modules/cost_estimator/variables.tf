# =============================
# Cost Estimator Module Variables
# =============================

variable "deployment_type" {
  description = "Type of deployment: 'aks', 'container_apps', or 'hybrid'"
  type        = string
  validation {
    condition     = contains(["aks", "container_apps", "hybrid"], var.deployment_type)
    error_message = "Deployment type must be 'aks', 'container_apps', or 'hybrid'."
  }
}

variable "azure_region" {
  description = "Azure region for pricing calculation"
  type        = string
  default     = "West Europe"
}

# AKS Configuration
variable "aks_sku_tier" {
  description = "AKS SKU tier: 'Free' or 'Standard'"
  type        = string
  default     = "Free"
}

variable "aks_node_count_avg" {
  description = "Average number of AKS nodes (for cost calculation)"
  type        = number
  default     = 2
}

variable "aks_os_disk_size_gb" {
  description = "OS disk size per AKS node in GB"
  type        = number
  default     = 40
}

variable "aks_load_balancer_sku" {
  description = "AKS load balancer SKU: 'Basic' or 'Standard'"
  type        = string
  default     = "Basic"
}

# Container Apps Configuration
variable "container_apps_config" {
  description = "Configuration for Container Apps"
  type = map(object({
    vcpu            = number
    memory_gb       = number
    min_replicas    = number
    max_replicas    = number
    monthly_requests = number
  }))
  default = {}
}

# Application Gateway
variable "enable_app_gateway" {
  description = "Enable Application Gateway"
  type        = bool
  default     = true
}

# Storage
variable "storage_account_size_gb" {
  description = "Storage account size in GB (for Terraform state, etc.)"
  type        = number
  default     = 10
}

variable "enable_acr" {
  description = "Enable Azure Container Registry"
  type        = bool
  default     = true
}

# Key Vault
variable "enable_key_vault" {
  description = "Enable Azure Key Vault"
  type        = bool
  default     = true
}

# DNS
variable "enable_private_dns" {
  description = "Enable Private DNS Zone"
  type        = bool
  default     = true
}

variable "enable_public_dns" {
  description = "Enable Public DNS Zone"
  type        = bool
  default     = true
}

# Monitoring
variable "log_analytics_ingestion_gb" {
  description = "Estimated Log Analytics ingestion in GB per month"
  type        = number
  default     = 20
}

variable "app_insights_ingestion_gb" {
  description = "Estimated Application Insights data in GB per month"
  type        = number
  default     = 10
}

# Jump Server
variable "enable_jump_server" {
  description = "Enable Jump Server VM"
  type        = bool
  default     = true
}

# Data Transfer
variable "data_transfer_gb" {
  description = "Estimated data transfer outbound in GB per month"
  type        = number
  default     = 50
}


