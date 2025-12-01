# # https://learn.microsoft.com/en-us/azure/application-gateway/ingress-controller-install-new
# # github.io/Azure/application-gateway-ingress-controller/blob/master/docs/setup/install.mod

# #---------------------------------------------------
# # The jsonencode() function converts a map to a JSON string, and jsondecode() then converts that JSON string back into a map.
# locals {
#   parameters = jsonencode({
#     "clientId" : "${module.service_principal.client_id}",
#     "clientSecret" : "${module.service_principal.client_secret}",
#     "tenantId" : "${module.service_principal.service_principal_tenant_id}",
#     "subscriptionId" : "5f5cdb3f-97e1-430f-9a81-0fb60687767a",
#     "activeDirectoryEndpointUrl" : "https://login.microsoftonline.com",
#     "resourceManagerEndpointUrl" : "https://management.azure.com/",
#     "activeDirectoryGraphResourceId" : "https://graph.windows.net/",
#     "sqlManagementEndpointUrl" : "https://management.core.windows.net:8443/",
#     "galleryEndpointUrl" : "https://gallery.azure.com/",
#     "managementEndpointUrl" : "https://management.core.windows.net/"
#   })
# }

# resource "helm_release" "AGIC" {
#   name       = "application-gateway-ingress-controller"
#   repository = "https://myexpsa.blob.core.windows.net/mytestcontainer"
#   chart      = "ingress-azure"
#   version    = "1.8.0" 
#   # namespace  = "default" 
#   cleanup_on_fail  = true
#   recreate_pods    = true
#   replace          = true

#   set =[
#     {
#     name  = "verbosityLevel"
#     value = "3"
#     },
#     {
#       name  = "appgw.subscriptionId"
#       value = "5f5cdb3f-97e1-430f-9a81-0fb60687767a"
#     },
#     {
#       name  = "appgw.resourceGroup"
#       value = var.resource_group_name
#     },
#     {
#       name  = "appgw.name"
#       value = "${module.appgateway.appgw_name}"
#     },
#     {
#       name  = "appgw.shared"
#       value = "false"
#     },
#     {
#       name  = "armAuth.type"
#       value = "servicePrincipal"
#     },
#     {
#       name  = "armAuth.secretJSON"
#       value = base64encode(local.parameters) # Pass the entire JSON-encoded string
#     },
#     {
#       name  = "rbac.enabled"
#       value = "true"
#     },
#     {
#       name  = "appgw.usePrivateIP"
#       value = "false"
#     },
#     {
#       name  = "ingressClassResource.enabled"
#       value = "true"
#     },
#     {
#       name  = "ingressClassResource.name"
#       value = "azure-application-gateway"
#     },
#     {
#       name  = "ingressClassResource.controllerValue"
#       value = "azure-application-gateway"
#     },
#     {
#       name  = "watchNamespace"
#       value = "" # or specific namespace if you prefer
#     }    
#   ]
#   depends_on = [ module.appgateway,module.aks]
# }
# agic_helm.tf
#create blob storage 
#download the helm chat file -done
#upload helm chat into blob storage 
resource "helm_release" "agic" {
  name       = "agic"
  repository = "https://sumstackstorage.blob.core.windows.net/agic-helm-chart"
  chart      = "ingress-azure"
  version    = "1.8.1" # example; pin a tested version

  namespace  = "default" # or "ingress-controllers"
  create_namespace = true

  set =[{
    name  = "appgw.subscriptionId"
    value = "${var.SUB_ID}"
  },
  {
    name  = "appgw.resourceGroup"
    value = var.resource_group_name
  },
   {
    name  = "appgw.name"
    value = "${module.appgateway.appgw_name}"
  },

  # MSI mode
   {
    name  = "armAuth.type"
    value = "msi"
  },
  # AGIC expects the UAMI's clientId here
   {
    name  = "armAuth.identityID"
    value = "${module.appgateway.agic_uami_client_id}"  #azurerm_user_assigned_identity.appgw_uami.client_id
  },

  # Ingress class for your resources
   {
    name  = "ingressClass"
    value = "azure/application-gateway"
  },

   {
    name  = "verbosityLevel"
    value = "3"
  }
]
  depends_on = [
    module.aks,module.appgateway,
    module.appgateway.uami_on_appgw_contributor
    
  ]
}
