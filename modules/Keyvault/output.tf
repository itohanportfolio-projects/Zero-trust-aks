output "keyvault_id" {
  description = "The ID of the keyvault"
  value       = azurerm_key_vault.kv.id
}

# output "key_vault_secret_uri" {
#   value       = azurerm_key_vault_secret.terraform_sp_secret.id
#   description = "URI of the Key Vault secret storing the SP client secret"

# }

