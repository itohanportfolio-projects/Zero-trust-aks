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

variable "vnet_name" {
  type = string
}

variable "vnet_address_space" {
  type = string
}

variable "subnet_web_prefix" {
  type = string
}

variable "subnet_app_prefix" {
  type = string
}

variable "subnet_db_prefix" {
  type = string
}

variable "subnet_appgateway_prefix" {
  type = string
}

variable "subnet_jumpserver_prefix" {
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