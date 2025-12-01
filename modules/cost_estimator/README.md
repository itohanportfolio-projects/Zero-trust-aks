# Cost Estimator Module

This Terraform module calculates estimated monthly and annual costs for Azure infrastructure deployments.

## Features

- **Multi-deployment support**: AKS, Container Apps, or Hybrid
- **Detailed breakdown**: Costs by category (compute, networking, storage, monitoring, security)
- **Automatic calculation**: Based on resource configurations
- **Formatted output**: Human-readable cost summary

## Usage

### Basic Usage

```hcl
module "cost_estimator" {
  source = "./modules/cost_estimator"
  
  deployment_type = "aks"
  azure_region    = "West Europe"
  
  # AKS Configuration
  aks_sku_tier         = "Free"
  aks_node_count_avg   = 2
  aks_os_disk_size_gb  = 40
  
  # Container Apps Configuration
  container_apps_config = {
    auth-service = {
      vcpu            = 1.0
      memory_gb       = 2
      min_replicas    = 2
      max_replicas    = 10
      monthly_requests = 1000000
    }
  }
  
  # Infrastructure Components
  enable_app_gateway  = true
  enable_acr          = true
  enable_key_vault    = true
  enable_jump_server  = true
  
  # Monitoring
  log_analytics_ingestion_gb = 20
  app_insights_ingestion_gb  = 10
}
```

### Viewing Cost Estimates

After running `terraform apply`, view costs:

```bash
# View cost summary
terraform output cost_summary

# View detailed cost breakdown
terraform output cost_estimate

# View cost file (if enabled)
cat cost_estimate.txt
```

## Outputs

### `cost_estimate`
Detailed cost breakdown including:
- Summary (total monthly/annual costs)
- Compute costs (AKS or Container Apps)
- Networking costs
- Storage costs
- Monitoring costs
- Security costs
- Costs by category

### `cost_summary`
Formatted text summary for display

### `monthly_cost_usd`
Total monthly cost in USD

### `annual_cost_usd`
Total annual cost in USD

## Pricing Notes

- Prices are based on **West Europe region (2024)**
- Prices should be updated periodically
- Actual costs may vary based on:
  - Actual usage patterns
  - Regional pricing differences
  - Discounts and reserved instances
  - Data transfer volumes

## Updating Prices

To update pricing, edit the `pricing` local variable in `main.tf`:

```hcl
pricing = {
  vm_standard_d2s_v4 = 0.092  # Update per hour rate
  # ... other prices
}
```

## Limitations

- Does not account for:
  - Reserved instances discounts
  - Spot instance pricing
  - Enterprise agreements
  - Free tier credits
  - Regional price variations

For accurate pricing, use:
- [Azure Pricing Calculator](https://azure.microsoft.com/pricing/calculator/)
- [Azure Cost Management](https://azure.microsoft.com/services/cost-management/)

## Integration

The module is automatically integrated into the main Terraform configuration. To disable:

```hcl
variable "enable_cost_estimation" {
  default = false
}
```


