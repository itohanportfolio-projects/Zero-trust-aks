terraform {
  required_providers {
    azurerm = {
      source  = "hashicorp/azurerm"
      version = ">= 4.0.0"
    }
  }

  required_version = ">= 1.11.3"
}

provider "azurerm" {
  features {}
  subscription_id = "28bd0151-49a1-4f64-98dd-83e52a36c026"
  # tenant_id       = "your-tenant-id"
  # client_id       = "your-client-id"
  # client_secret   = "your-client-secret"
}
provider "helm" {
  kubernetes {
    config_path    = "~/.kube/config"
    config_context = var.k8s_context_name # e.g., "dev-cluster"
  }
}


#argocd ~ seperate the argo CD bootstrap and execute sepately after aks is successful
resource "helm_release" "argocd" {
  name             = "argocd"
  repository       = "https://argoproj.github.io/argo-helm"
  chart            = "argo-cd"
  namespace        = "argocd"
  create_namespace = true
  timeout          = 600

  set {
    name  = "server.service.type"
    value = "LoadBalancer"
  }

  set {
    name  = "server.service.annotations.service\\.beta\\.kubernetes\\.io/azure-load-balancer-internal"
    value = "true"
  }

  # Optional: Use specific internal IP allocation (Azure will auto-assign one from the subnet if omitted)
  # set {
  #   name  = "server.service.loadBalancerIP"
  #   value = "10.0.1.50"  # Example internal IP from subnet
  # }
}