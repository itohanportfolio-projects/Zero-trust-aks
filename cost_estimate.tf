# # =============================
# # Cost Estimation Output
# # This file outputs cost estimates after terraform apply
# # =============================

# # Output cost estimates to console and file
# resource "local_file" "cost_estimate" {
#   count    = var.enable_cost_estimation ? 1 : 0
#   content  = module.cost_estimator.cost_summary
#   filename = "${path.module}/cost_estimate.txt"
# }

# # Output cost estimates
# output "cost_estimate" {
#   description = "Infrastructure cost estimate (detailed)"
#   value       = var.enable_cost_estimation ? module.cost_estimator.cost_estimate : null
#   sensitive   = false
# }

# output "cost_summary" {
#   description = "Formatted cost summary text"
#   value       = var.enable_cost_estimation ? module.cost_estimator.cost_summary : null
# }

# output "monthly_cost_usd" {
#   description = "Total estimated monthly cost in USD"
#   value       = var.enable_cost_estimation ? module.cost_estimator.cost_estimate.summary.total_monthly_usd : null
# }

# output "annual_cost_usd" {
#   description = "Total estimated annual cost in USD"
#   value       = var.enable_cost_estimation ? module.cost_estimator.cost_estimate.summary.total_annual_usd : null
# }

