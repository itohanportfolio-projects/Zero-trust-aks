# =============================
# # File: environments/dev/backend.tf
# # # =============================
# terraform {
#   backend "azurerm" {
#     resource_group_name  = "rg-dev-tstate"
#     storage_account_name = "devterraformtfstate"
#     container_name       = "dev-tfstate-container"
#     key                  = "dev.terraform.tfstate"
#   }
# } 