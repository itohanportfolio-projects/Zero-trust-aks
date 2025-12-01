terraform {
  required_providers {
    azurerm = {
      source  = "hashicorp/azurerm"
      version = ">= 4.0.0"
    }
    # azuread = {
    #   source  = "hashicorp/azuread"
    #   version = "3.1.0"
    # }
    kubernetes = {
      source  = "hashicorp/kubernetes"
      version = "2.36.0"
    }
    helm = {
      source  = "hashicorp/helm"
      version = "3.0.0-pre2"
    }
  }

  #azuredns-secret
  required_version = ">= 1.11.3"
}

# data "azurerm_key_vault" "terraform_kv" {
#   name                = "dev-test-kv"
#   resource_group_name = var.resource_group_name
# }

# data "azurerm_key_vault_secret" "terraform_sp_secret" {
#   name         = "terraform-sp-secret"
#   key_vault_id = data.azurerm_key_vault.terraform_kv.id
#   # data.azurerm_key_vault.terraform_kv.id
# }

provider "azurerm" {
  features {
    resource_group {
      prevent_deletion_if_contains_resources = false
    }
    key_vault {
      purge_soft_delete_on_destroy    = true
      recover_soft_deleted_key_vaults = true
    }
  }
  subscription_id = "xxxxx-xxxxx-xxxxx-xxxxx" #var.SUB_ID
  tenant_id       = var.tenant_id
  client_id       = var.client_id
  client_secret   = var.client_secret #data.azurerm_key_vault_secret.terraform_sp_secret.value  #get secret value from vault stored 
}
provider "azuread" {}

provider "helm" {
  kubernetes = {
    host                   = module.aks.kube_config.host
    client_certificate     = base64decode(module.aks.kube_config.client_certificate)
    client_key             = base64decode(module.aks.kube_config.client_key)
    cluster_ca_certificate = base64decode(module.aks.kube_config.cluster_ca_certificate)
  }
}