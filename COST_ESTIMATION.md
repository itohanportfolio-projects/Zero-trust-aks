# Infrastructure Cost Estimation
## Sumstack Azure Infrastructure - AKS vs Container Apps Comparison

**Region:** West Europe  
**Currency:** USD  
**Pricing Date:** 2024 (Prices subject to change)

---

## Executive Summary

This document provides detailed cost estimates for provisioning the Sumstack infrastructure using two different approaches:

1. **AKS (Azure Kubernetes Service)** - Traditional container orchestration
2. **ACA (Azure Container Apps)** - Serverless container platform

### Quick Comparison

| Scenario | Monthly Cost | Best For |
|----------|--------------|----------|
| **AKS Deployment** | ~$450-650/month | Full Kubernetes control, complex workloads |
| **ACA Deployment** | ~$150-300/month | Simplified operations, serverless scaling |

---

## Common Infrastructure Costs

These costs apply to both scenarios:

### Networking & Security

| Resource | Specification | Monthly Cost |
|----------|---------------|--------------|
| **Application Gateway v2** | Standard_v2, 1 capacity unit, Zone 1 | $0.024/hour × 730 = **$17.52** |
| **Public IP (Static)** | Standard SKU | **$0.005/hour × 730 = $3.65** |
| **Virtual Network** | Basic VNet | **Free** |
| **Network Security Groups** | Per NSG | **Free** |
| **Subnets** | Multiple subnets | **Free** |
| **Private DNS Zone** | 1 zone | **$0.18/month** |
| **Public DNS Zone** | 1 zone | **$0.50/month** |
| **Data Transfer (Outbound)** | First 5GB free, then $0.087/GB | **~$10-50/month** (varies) |
| **VNet Peering** | None in this setup | **Free** |

**Subtotal (Networking): ~$32-70/month**

### Security & Secrets Management

| Resource | Specification | Monthly Cost |
|----------|---------------|--------------|
| **Key Vault Standard** | Standard tier, RBAC mode | **$0.03/month** |
| **Key Vault Operations** | 10,000 operations/month (free tier) | **Free** |
| **Managed Identities** | User-assigned (3 identities) | **Free** |

**Subtotal (Security): ~$0.03/month**

### Monitoring & Logging

| Resource | Specification | Monthly Cost |
|----------|---------------|--------------|
| **Log Analytics Workspace** | Pay-as-you-go, 30-day retention | **$2.76/GB ingested** |
| **Application Insights** | Basic tier, 90-day retention | **First 5GB free/month** |
| **Log Ingestion** | Estimated 10-50GB/month | **~$28-138/month** |
| **Application Insights Data** | Beyond 5GB free tier | **~$2.50/GB** |

**Subtotal (Monitoring): ~$30-150/month** (varies by usage)

### Management & Operations

| Resource | Specification | Monthly Cost |
|----------|---------------|--------------|
| **Jump Server** | Standard_B2s (2 vCPU, 4GB RAM) | **$0.10/hour × 730 = $73/month** |
| **Storage Account** | Standard LRS, for Terraform state | **~$0.02/month** |
| **Container Registry (ACR)** | Basic tier, 10GB storage | **$5/month** |
| **Container Registry Data Transfer** | Outbound to services | **~$5-10/month** |

**Subtotal (Management): ~$83-88/month**

### **Total Common Infrastructure: ~$145-348/month**

---

## Scenario 1: AKS Deployment Costs

### AKS Cluster Components

| Resource | Specification | Monthly Cost |
|----------|---------------|--------------|
| **AKS Control Plane** | Free tier (no SLA) | **Free** |
| **AKS Control Plane (Standard)** | Standard tier with SLA | **$0.10/hour × 730 = $73/month** (optional) |
| **Node Pool VMs** | Standard_D2s_v4 (2 vCPU, 8GB RAM) | **$0.092/hour × 730 = $67.16/month per node** |
| **Node Pool (Auto-scaling)** | 1-3 nodes (average 2 nodes) | **$67.16 × 2 = $134.32/month** |
| **OS Disks** | Premium SSD, 40GB per node × 2 nodes | **40GB × $0.10/GB × 2 = $8/month** |
| **Standard Load Balancer** | Basic (included), Standard (if needed) | **Free** (Basic) or **~$18/month** (Standard) |
| **Container Storage** | Ephemeral storage (included) | **Free** |

**Subtotal (AKS): ~$134-225/month**

### AKS Application Deployment

| Component | Specification | Monthly Cost |
|-----------|---------------|--------------|
| **Ingress Controller (NGINX)** | Deployed as pods | **Included in node costs** |
| **Auth Service Pods** | 2 replicas, ~1 vCPU, 2GB RAM each | **Included in node costs** |
| **Product Service Pods** | 2 replicas, ~1 vCPU, 2GB RAM each | **Included in node costs** |
| **ArgoCD** | GitOps controller pods | **Included in node costs** |
| **System Pods** | Kube-system, monitoring, etc. | **Included in node costs** |

**Note:** All pods run on the same node pool VMs, so no additional compute costs.

### AKS Total Monthly Cost

| Category | Monthly Cost |
|----------|--------------|
| Common Infrastructure | $145-348 |
| AKS Cluster (Free tier) | $142-225 |
| **Total (AKS with Free tier)** | **$287-573/month** |
| **Total (AKS with Standard tier)** | **$360-646/month** |

### AKS Annual Cost Estimate

- **With Free tier:** $3,444 - $6,876/year
- **With Standard tier:** $4,320 - $7,752/year

---

## Scenario 2: Azure Container Apps (ACA) Deployment Costs

### Container Apps Environment

| Resource | Specification | Monthly Cost |
|----------|---------------|--------------|
| **Container Apps Environment** | Consumption workload profile | **Free** (no base cost) |
| **VNet Integration** | Subnet delegation | **Free** |
| **Internal Load Balancer** | Basic (included) | **Free** |

**Subtotal (Environment): Free**

### Container Apps (Consumption Pricing)

Container Apps uses consumption-based pricing:
- **vCPU:** $0.000012/second = $0.0432/hour (~$31.54/month per vCPU)
- **Memory:** $0.0000015/GB-second = $0.0054/GB-hour (~$3.94/month per GB)
- **Requests:** $0.0000004 per request (first 2M requests free/month)
- **Environment:** Free (no base cost)

**Pricing Formula:**
- vCPU cost per month = vCPU × replicas × $31.54
- Memory cost per month = Memory (GB) × replicas × $3.94

#### Auth Service Container App

| Metric | Configuration | Calculation | Monthly Cost |
|--------|---------------|-------------|--------------|
| **vCPU** | 1.0 vCPU, 2 replicas (min), 10 (max), avg 3 replicas | 1.0 × 3 × $31.54 = | **$94.62** |
| **Memory** | 2GB, 3 avg replicas | 2GB × 3 × $3.94 = | **$23.64** |
| **Requests** | 1M requests/month (beyond free tier) | (1M - 2M free) × $0.0000004 = | **Free** |

**Auth Service Subtotal: ~$118/month** (at 3 replicas average)

#### Product Service Container App

| Metric | Configuration | Calculation | Monthly Cost |
|--------|---------------|-------------|--------------|
| **vCPU** | 1.0 vCPU, 2 replicas (min), 10 (max), avg 3 replicas | 1.0 × 3 × $31.54 = | **$94.62** |
| **Memory** | 2GB, 3 avg replicas | 2GB × 3 × $3.94 = | **$23.64** |
| **Requests** | 1M requests/month (beyond free tier) | (1M - 2M free) × $0.0000004 = | **Free** |

**Product Service Subtotal: ~$118/month** (at 3 replicas average)

**Note:** At minimum replicas (2 each), costs would be:
- Auth Service: ~$79/month (1.0 vCPU × 2 × $31.54 + 2GB × 2 × $3.94)
- Product Service: ~$79/month
- **Total Container Apps: ~$158/month**

### Container Apps Cost Scenarios

| Scenario | Avg Replicas | vCPU per App | Memory per App | Monthly Cost per App | Total (2 apps) |
|----------|--------------|--------------|----------------|---------------------|----------------|
| **Minimum Scale** | 2 each | 1.0 vCPU | 2GB | ~$79 | **~$158/month** |
| **Medium Scale** | 3 each | 1.0 vCPU | 2GB | ~$118 | **~$236/month** |
| **High Scale** | 5 each | 1.0 vCPU | 2GB | ~$197 | **~$394/month** |
| **Optimized (Small)** | 2 each | 0.5 vCPU | 1GB | ~$40 | **~$80/month** |

### Container Apps Total Monthly Cost

| Category | Monthly Cost (Min Scale) | Monthly Cost (Med Scale) | Monthly Cost (Optimized) |
|----------|-------------------------|--------------------------|--------------------------|
| Common Infrastructure | $145-348 | $145-348 | $145-348 |
| Container Apps Environment | $0 | $0 | $0 |
| Auth Service | $79 | $118 | $40 |
| Product Service | $79 | $118 | $40 |
| **Total** | **$303-506/month** | **$381-584/month** | **$225-428/month** |

### Container Apps Annual Cost Estimate

- **Optimized (0.5 vCPU, 1GB, 2 replicas):** $2,700 - $5,136/year
- **Minimum scale (1.0 vCPU, 2GB, 2 replicas):** $3,636 - $6,072/year
- **Medium scale (1.0 vCPU, 2GB, 3 replicas):** $4,572 - $7,008/year

---

## Detailed Cost Comparison

### Side-by-Side Comparison

| Component | AKS (Free Tier) | AKS (Standard) | ACA (Opt Scale) | ACA (Min Scale) | ACA (Med Scale) |
|----------|-----------------|----------------|-----------------|-----------------|-----------------|
| **Common Infrastructure** | $145-348 | $145-348 | $145-348 | $145-348 | $145-348 |
| **Compute (Nodes/Apps)** | $142 | $215 | $80 | $158 | $236 |
| **Storage** | $8 | $8 | $0 | $0 | $0 |
| **Load Balancer** | $0-18 | $0-18 | $0 | $0 | $0 |
| **Monitoring** | $30-150 | $30-150 | $30-150 | $30-150 | $30-150 |
| **Total Monthly** | **$287-573** | **$360-646** | **$255-578** | **$333-656** | **$411-734** |
| **Annual** | **$3,444-6,876** | **$4,320-7,752** | **$3,060-6,936** | **$3,996-7,872** | **$4,932-8,808** |

### Cost Breakdown by Category

#### AKS Deployment (Free Tier)
```
Compute (AKS Nodes):        $142/month
Storage (OS Disks):         $8/month
Networking:                 $32-70/month
Monitoring:                 $30-150/month
Security:                   $0.03/month
Management:                 $83-88/month
─────────────────────────────────────────
Total:                      $287-573/month
```

#### Container Apps Deployment (Min Scale)
```
Compute (Container Apps):  $158/month
Networking:                 $32-70/month
Monitoring:                 $30-150/month
Security:                   $0.03/month
Management:                 $83-88/month
─────────────────────────────────────────
Total:                      $303-556/month
```

---

## Cost Optimization Recommendations

### For AKS Deployment

1. **Use Free Tier Control Plane** (if SLA not required)
   - Savings: $73/month

2. **Optimize Node Pool Sizing**
   - Use right-sized VMs (D2s_v4 is good for dev)
   - Consider burstable VMs (B-series) for dev/test
   - Savings: $20-40/month

3. **Enable Cluster Autoscaler**
   - Scale down during off-hours
   - Savings: $30-50/month

4. **Use Spot Instances** (for dev/test)
   - Up to 90% discount
   - Savings: $60-100/month

5. **Optimize Log Analytics Retention**
   - Reduce from 90 to 30 days
   - Savings: $20-50/month

**Potential AKS Savings: $130-313/month**

### For Container Apps Deployment

1. **Scale to Zero** (when possible)
   - Use min replicas = 0 for non-critical services
   - Savings: Variable, up to 50% reduction

2. **Right-Size Resources**
   - Use 0.5 vCPU and 1GB RAM if sufficient
   - Savings: 50% compute cost reduction (~$40/month per app)

3. **Optimize Replica Counts**
   - Use min replicas = 1 instead of 2
   - Savings: ~$40/month per app

4. **Use Consumption Plan Efficiently**
   - Scale down during low-traffic periods
   - Savings: 30-40% during off-peak

5. **Monitor and Alert on Costs**
   - Set budget alerts
   - Implement auto-scaling policies

**Potential ACA Savings: $80-160/month**

---

## When to Choose Each Option

### Choose AKS If:

✅ **Cost is a primary concern** (AKS is significantly cheaper at scale)  
✅ **You need full Kubernetes control** (CRDs, operators, custom resources)  
✅ **You have Kubernetes expertise** (team can manage cluster)  
✅ **Predictable workloads** (steady resource needs)  
✅ **Complex networking requirements** (service mesh, custom CNI)  
✅ **Multi-tenant workloads** (namespace isolation)

**Best for:** Production workloads with steady traffic, teams with K8s expertise

### Choose Container Apps If:

✅ **Simplified operations** (no cluster management)  
✅ **Variable traffic patterns** (spiky workloads)  
✅ **Serverless scaling** (scale to zero when idle)  
✅ **Faster deployment** (no cluster provisioning)  
✅ **Built-in Dapr integration** (microservices mesh)  
✅ **Event-driven architectures** (Azure Functions, Event Grid)

**Best for:** Microservices, event-driven apps, variable workloads, teams wanting simplicity

---

## Hybrid Approach Cost

You can run both AKS and Container Apps:

| Component | Monthly Cost |
|-----------|--------------|
| Common Infrastructure | $145-348 |
| AKS Cluster (Free tier, 2 nodes) | $142 |
| Container Apps (1 app, 2 replicas, 1.0 vCPU, 2GB) | $79 |
| **Total** | **$366-569/month** |

**Use Case:** AKS for stable workloads, Container Apps for variable/spiky workloads

---

## Cost Monitoring & Budget Alerts

### Recommended Budget Alerts

1. **Monthly Budget:** $500/month (AKS) or $1,500/month (ACA)
2. **Cost Anomaly Detection:** Alert on 20% increase
3. **Resource-Level Alerts:** Monitor compute costs specifically

### Cost Management Tools

- **Azure Cost Management + Billing**
- **Azure Advisor** (cost recommendations)
- **Azure Policy** (enforce cost controls)
- **Tags** (cost allocation by project/environment)

---

## Additional Considerations

### Reserved Instances (AKS)

For AKS, you can use Azure Reserved VM Instances:
- **1-year commitment:** 30-40% discount
- **3-year commitment:** 50-60% discount
- **Savings:** $40-80/month on node costs

### Dev/Test Pricing

If using Azure Dev/Test subscription:
- **AKS:** Up to 55% discount on VMs
- **Container Apps:** No discount
- **Savings:** $60-80/month

---

## Summary Tables

### Monthly Cost Ranges

| Deployment | Low Estimate | High Estimate | Best For |
|------------|--------------|---------------|----------|
| **AKS (Free)** | $287 | $573 | Budget-conscious, K8s teams |
| **AKS (Standard)** | $360 | $646 | Production with SLA |
| **ACA (Optimized)** | $255 | $578 | Minimal resource usage |
| **ACA (Min Scale)** | $333 | $656 | Simple, variable workloads |
| **ACA (Med Scale)** | $411 | $734 | Moderate traffic serverless |

### Annual Cost Estimates

| Deployment | Low Estimate | High Estimate |
|------------|--------------|---------------|
| **AKS (Free)** | $3,444 | $6,876 |
| **AKS (Standard)** | $4,320 | $7,752 |
| **ACA (Optimized)** | $3,060 | $6,936 |
| **ACA (Min Scale)** | $3,996 | $7,872 |
| **ACA (Med Scale)** | $4,932 | $8,808 |

---

## Important Notes

1. **Pricing is Region-Specific:** West Europe pricing used. Other regions may vary by ±10-20%.

2. **Prices Change:** Azure pricing is subject to change. Check [Azure Pricing Calculator](https://azure.microsoft.com/pricing/calculator/) for current rates.

3. **Data Transfer Costs:** Can vary significantly based on usage. Estimate assumes moderate outbound traffic.

4. **Monitoring Costs:** Vary based on log volume. Estimate assumes 10-50GB/month ingestion.

5. **Reserved Instances:** Not included in estimates but can provide 30-60% savings for AKS.

6. **Free Tier Credits:** Azure Free Account provides $200 credit for first month. Not included in estimates.

7. **Spot Instances:** Can reduce AKS costs by up to 90% but not suitable for production.

---

## Next Steps

1. **Use Azure Pricing Calculator** to get exact pricing for your region
2. **Set up Cost Alerts** in Azure Cost Management
3. **Review Azure Advisor** for cost optimization recommendations
4. **Consider Reserved Instances** for AKS if committing to 1-3 years
5. **Implement Auto-Scaling** to optimize costs based on actual usage

---

**Document Version:** 1.0  
**Last Updated:** 2024  
**Pricing Source:** Azure Pricing (West Europe, 2024)

