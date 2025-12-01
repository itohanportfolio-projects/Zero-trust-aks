# Infrastructure Documentation
## Sumstack Azure Infrastructure - Production Environment

**Version:** 1.0  
**Last Updated:** 2024  
**Environment:** Development/Production  
**Location:** West Europe

---

## Table of Contents

1. [Executive Summary](#executive-summary)
2. [Architecture Overview](#architecture-overview)
3. [Network Architecture](#network-architecture)
4. [Security Architecture](#security-architecture)
5. [Infrastructure Components](#infrastructure-components)
6. [Zero Trust Implementation](#zero-trust-implementation)
7. [Deployment Guide](#deployment-guide)
8. [Operational Procedures](#operational-procedures)
9. [Troubleshooting](#troubleshooting)
10. [Appendix](#appendix)

---

## Executive Summary

This document provides comprehensive documentation for the Sumstack Azure infrastructure, which implements a production-ready, zero-trust security model. The infrastructure is designed to support containerized applications with high availability, scalability, and security.

### Key Features

- **Zero Trust Security Model**: Network isolation, managed identities, and least privilege access
- **Hybrid Container Platform**: Azure Kubernetes Service (AKS) and Azure Container Apps
- **Secure Networking**: Private endpoints, VNet integration, and NSG rules
- **Centralized Secrets Management**: Azure Key Vault with RBAC
- **CI/CD Integration**: ArgoCD for GitOps-based deployments
- **Monitoring & Logging**: Application Insights and Log Analytics Workspace

---

## Architecture Overview

### High-Level Architecture Diagram

```mermaid
graph TB
    subgraph "Internet"
        Users[Users/Applications]
    end
    
    subgraph "Azure Public DNS"
        PublicDNS[sumstack.co<br/>Public DNS Zone]
    end
    
    subgraph "Azure Application Gateway"
        AppGW[Application Gateway v2<br/>Standard SKU<br/>WAF Enabled]
        PIP[Public IP Address]
    end
    
    subgraph "Azure Virtual Network - 10.10.0.0/16"
        subgraph "App Gateway Subnet - 10.10.4.0/24"
            AppGWSubnet[Application Gateway]
        end
        
        subgraph "APIM Subnet - 10.10.5.0/24"
            APIM[Azure API Management]
        end
        
        subgraph "App Subnet - 10.10.6.0/24"
            AKS[Azure Kubernetes Service<br/>Private Cluster<br/>RBAC Enabled]
        end
        
        subgraph "Container Apps Subnet - 10.10.8.0/24"
            CA[Azure Container Apps<br/>Internal Load Balancer]
        end
        
        subgraph "Database Subnet - 10.10.7.0/24"
            SQL[Azure SQL Database<br/>Private Endpoint]
        end
        
        subgraph "Jump Server Subnet - 10.10.3.0/24"
            JumpServer[Jump Server<br/>Linux VM]
        end
    end
    
    subgraph "Azure Services"
        KV[Azure Key Vault<br/>RBAC Mode<br/>Secrets Management]
        ACR[Azure Container Registry<br/>sumstackco.azurecr.io]
        LAW[Log Analytics Workspace]
        AI[Application Insights]
    end
    
    subgraph "AKS Cluster"
        Ingress[NGINX Ingress Controller<br/>AGIC Integration]
        AuthPod[Auth Service Pods]
        ProductPod[Product Service Pods]
        ArgoCD[ArgoCD<br/>GitOps Controller]
    end
    
    Users -->|HTTPS| PublicDNS
    PublicDNS -->|DNS Resolution| PIP
    PIP -->|HTTPS:443| AppGW
    AppGW -->|HTTP:80| Ingress
    AppGW -->|HTTPS:443| CA
    Ingress -->|Internal| AuthPod
    Ingress -->|Internal| ProductPod
    AuthPod -->|Private Endpoint| SQL
    ProductPod -->|Private Endpoint| SQL
    CA -->|Managed Identity| KV
    CA -->|Managed Identity| ACR
    AKS -->|Managed Identity| KV
    AKS -->|Managed Identity| ACR
    ArgoCD -->|GitOps| AKS
    
    style Users fill:#e1f5ff
    style AppGW fill:#ffeb3b
    style AKS fill:#4caf50
    style CA fill:#2196f3
    style KV fill:#f44336
    style SQL fill:#9c27b0
```

---

## Network Architecture

### Network Topology

```mermaid
graph LR
    subgraph "VNet: 10.10.0.0/16"
        subgraph "Subnet 1: Jump Server"
            JS[10.10.3.0/24<br/>Jump Server]
        end
        
        subgraph "Subnet 2: App Gateway"
            AG[10.10.4.0/24<br/>Application Gateway]
        end
        
        subgraph "Subnet 3: APIM"
            AP[10.10.5.0/24<br/>API Management]
        end
        
        subgraph "Subnet 4: AKS"
            AK[10.10.6.0/24<br/>Kubernetes Cluster]
        end
        
        subgraph "Subnet 5: Database"
            DB[10.10.7.0/24<br/>SQL Database]
        end
        
        subgraph "Subnet 6: Container Apps"
            CA[10.10.8.0/24<br/>Container Apps Env]
        end
    end
    
    JS -.->|SSH:22| AG
    AG -->|HTTP:80<br/>HTTPS:443| AK
    AG -->|HTTPS:443| CA
    AK -->|Port 1433| DB
    CA -->|Private Endpoint| DB
    
    style JS fill:#ff9800
    style AG fill:#ffeb3b
    style AK fill:#4caf50
    style CA fill:#2196f3
    style DB fill:#9c27b0
```

### Network Security Groups (NSG) Configuration

| NSG Name | Subnet | Key Rules |
|----------|--------|-----------|
| nsg-jumpserver | subnet-jumpserver | Allow SSH from Bastion (22) |
| nsg-appgateway | subnet-appgateway | Allow GatewayManager (65200-65535), Allow VNet (80,443) |
| nsg-app | subnet-app | Allow Internal (80,443), Allow App Gateway → App |
| nsg-db | subnet-db | Allow App Subnet → DB (1433) |
| nsg-apim | subnet-apim | Allow HTTP/HTTPS from App Gateway |

### DNS Configuration

#### Public DNS Zone: `sumstack.co`
- **external.sumstack.co** → APIM Public IP (48.222.243.85)

#### Private DNS Zone: `sumstack.internal`
- **auth-api.sumstack.internal** → Application Gateway (10.10.4.8)
- **products-api.sumstack.internal** → Application Gateway (10.10.4.8)
- **container-apps.internal** → Container Apps Environment (Static IP)

---

## Security Architecture

### Zero Trust Security Model

```mermaid
graph TB
    subgraph "Identity Layer"
        MI[Managed Identities<br/>User-Assigned]
        RBAC[Azure RBAC<br/>Role-Based Access]
        SP[Service Principal<br/>Terraform Automation]
    end
    
    subgraph "Network Security Layer"
        VNet[Virtual Network<br/>Isolation]
        NSG[Network Security Groups<br/>Least Privilege Rules]
        PE[Private Endpoints<br/>No Public Access]
        ILB[Internal Load Balancers]
    end
    
    subgraph "Secrets Management"
        KV[Key Vault<br/>RBAC Mode]
        Secrets[Secrets/Keys/Certificates]
        AccessPolicy[Access Policies<br/>Managed Identity Only]
    end
    
    subgraph "Application Security"
        TLS[TLS/HTTPS Only]
        WAF[Web Application Firewall]
        Dapr[Dapr Service Mesh]
        PodIdentity[Pod Managed Identity]
    end
    
    subgraph "Monitoring & Compliance"
        Logs[Log Analytics<br/>Audit Trail]
        Insights[Application Insights<br/>Threat Detection]
        Diagnostic[Diagnostic Settings]
    end
    
    MI --> RBAC
    MI --> KV
    VNet --> NSG
    VNet --> PE
    NSG --> ILB
    KV --> Secrets
    KV --> AccessPolicy
    TLS --> WAF
    WAF --> Dapr
    Dapr --> PodIdentity
    Logs --> Insights
    Insights --> Diagnostic
    
    style MI fill:#4caf50
    style KV fill:#f44336
    style NSG fill:#ff9800
    style WAF fill:#ffeb3b
```

### Security Controls Matrix

| Control | Implementation | Status |
|---------|---------------|--------|
| **Network Isolation** | VNet with dedicated subnets, NSG rules | ✅ Implemented |
| **Private Endpoints** | Internal load balancers, no public IPs | ✅ Implemented |
| **Managed Identity** | User-assigned identities for all services | ✅ Implemented |
| **Key Vault** | RBAC mode, managed identity access | ✅ Implemented |
| **TLS/HTTPS** | TLS termination at App Gateway | ✅ Implemented |
| **WAF** | Application Gateway WAF v2 | ✅ Implemented |
| **RBAC** | Role-based access control enabled | ✅ Implemented |
| **Audit Logging** | Log Analytics and Application Insights | ✅ Implemented |
| **Secrets Rotation** | Key Vault secret versioning | ✅ Implemented |
| **Pod Security** | Pod managed identities, Dapr | ✅ Implemented |

---

## Infrastructure Components

### 1. Azure Kubernetes Service (AKS)

**Module:** `modules/aks`

**Configuration:**
- **Cluster Type:** Private Cluster (no public API endpoint)
- **Kubernetes Version:** Latest stable (auto-selected)
- **RBAC:** Enabled
- **Network Plugin:** Azure CNI
- **Load Balancer:** Standard SKU
- **Auto-scaling:** Enabled (1-3 nodes)
- **Node Pool:**
  - VM Size: Standard_D2s_v4
  - OS Disk: 40 GB
  - Max Pods: 100 per node
  - Subnet: subnet-app (10.10.6.0/24)

**Managed Identity:**
- User-assigned managed identity for cluster operations
- ACR pull permissions via managed identity

**Key Features:**
- Private cluster endpoint
- Azure CNI networking
- Auto-scaling node pools
- SSH key-based access

### 2. Azure Container Apps

**Module:** `modules/container_apps`

**Configuration:**
- **Environment:** Internal load balancer (zero trust)
- **Infrastructure Subnet:** subnet-container-apps (10.10.8.0/24)
- **Workload Profiles:** Consumption
- **Dapr:** Enabled for service mesh
- **Monitoring:** Application Insights integration

**Applications:**
- **auth-service:** Authentication service (2-10 replicas)
- **product-service:** Product API service (2-10 replicas)

**Zero Trust Features:**
- Internal ingress only
- Key Vault secrets integration
- Managed identity for ACR pull
- Health probes (liveness/readiness)
- Dapr for secure service-to-service communication

### 3. Application Gateway

**Module:** `modules/appgateway`

**Configuration:**
- **SKU:** Standard_v2
- **Capacity:** 1 (auto-scaling enabled)
- **Zones:** Zone 1
- **WAF:** Enabled (v2)
- **Public IP:** Standard SKU
- **Subnet:** subnet-appgateway (10.10.4.0/24)

**Features:**
- SSL/TLS termination
- Web Application Firewall
- Path-based routing
- Health probes
- Backend pool management

**Integration:**
- AGIC (Application Gateway Ingress Controller) for AKS
- Direct backend to Container Apps

### 4. Virtual Network

**Module:** `modules/vnet`

**Configuration:**
- **Address Space:** 10.10.0.0/16
- **Location:** West Europe
- **Subnets:**
  - subnet-jumpserver: 10.10.3.0/24
  - subnet-appgateway: 10.10.4.0/24
  - subnet-apim: 10.10.5.0/24
  - subnet-app: 10.10.6.0/24 (AKS)
  - subnet-db: 10.10.7.0/24
  - subnet-container-apps: 10.10.8.0/24

**Network Security:**
- NSG attached to each subnet
- Custom rules for least privilege access
- GatewayManager service tag allowed for App Gateway

### 5. Azure Key Vault

**Module:** `modules/Keyvault`

**Configuration:**
- **SKU:** Standard
- **RBAC Mode:** Enabled
- **Soft Delete:** Enabled (7 days retention)
- **Purge Protection:** Enabled
- **Network ACLs:** Configured (restricted access)

**Stored Secrets:**
- Service principal credentials
- SSH private keys
- Database connection strings
- JWT secrets
- TLS certificates

**Access:**
- Managed identities only
- RBAC-based permissions
- No access policies (RBAC mode)

### 6. Azure Container Registry (ACR)

**Configuration:**
- **Name:** sumstackco.azurecr.io
- **Resource Group:** rg-dev
- **Access:** Managed identity authentication

**Integration:**
- AKS cluster pull access via managed identity
- Container Apps pull access via managed identity
- No credential storage required

### 7. ArgoCD

**Module:** `modules/argocd`

**Configuration:**
- **Namespace:** argocd
- **Service Type:** LoadBalancer (Internal)
- **Chart:** argo-cd (Helm)
- **Repository:** https://argoproj.github.io/argo-helm

**Features:**
- GitOps-based deployments
- Internal load balancer
- Kubernetes resource management
- Application synchronization

### 8. Log Analytics & Application Insights

**Configuration:**
- **Log Analytics Workspace:** Centralized logging
- **Retention:** 30-90 days (configurable)
- **Application Insights:** Application monitoring
- **Integration:** All services send logs/metrics

**Data Sources:**
- AKS cluster logs
- Container Apps logs
- Application Gateway logs
- Custom application metrics

### 9. Jump Server

**Configuration:**
- **OS:** Ubuntu 22.04 LTS
- **Size:** Standard_B2s
- **Subnet:** subnet-jumpserver
- **Public IP:** Static Standard
- **Access:** SSH (port 22)

**Purpose:**
- Secure access to private resources
- Troubleshooting and maintenance
- AKS cluster access point

---

## Zero Trust Implementation

### Principles Applied

1. **Never Trust, Always Verify**
   - All network communication is authenticated
   - Managed identities replace passwords
   - Private endpoints for all services

2. **Least Privilege Access**
   - NSG rules allow only required traffic
   - RBAC permissions are minimal
   - Key Vault access is identity-based only

3. **Assume Breach**
   - Network segmentation
   - Encrypted communication (TLS)
   - Audit logging for all actions
   - Threat detection via Application Insights

### Implementation Details

#### Network Security
- **VNet Isolation:** All resources in private VNet
- **NSG Rules:** Explicit allow rules only
- **Private Endpoints:** No public internet access
- **Internal Load Balancers:** Container Apps use internal LB

#### Identity & Access
- **Managed Identities:** All services use user-assigned identities
- **No Secrets in Code:** All secrets in Key Vault
- **RBAC:** Role-based access control for all resources
- **Service Principal:** Terraform automation only

#### Secrets Management
- **Key Vault RBAC:** RBAC mode (no access policies)
- **Managed Identity Access:** Services access via identities
- **Secret Rotation:** Versioning enabled
- **Audit Logging:** All access logged

#### Application Security
- **TLS/HTTPS:** All external communication encrypted
- **WAF:** Web Application Firewall at edge
- **Dapr:** Service mesh for secure inter-service communication
- **Health Probes:** Liveness and readiness checks

#### Monitoring & Compliance
- **Log Analytics:** Centralized logging
- **Application Insights:** Application monitoring
- **Diagnostic Settings:** All resources send logs
- **Retention Policies:** Configurable retention periods

---

## Deployment Guide

### Prerequisites

1. **Azure CLI** installed and configured
2. **Terraform** >= 1.11.3
3. **kubectl** for Kubernetes management
4. **Helm** for ArgoCD deployment
5. **Azure Subscription** with appropriate permissions
6. **Service Principal** with Contributor role

### Step 1: Configure Variables

Create `terraform.tfvars`:

```hcl
resource_group_name         = "rg-dev-network"
location                    = "West Europe"
vnet_name                   = "vnet-dev"
vnet_address_space          = "10.10.0.0/16"
subnet_app_prefix           = "10.10.6.0/24"
subnet_appgateway_prefix    = "10.10.4.0/24"
subnet_db_prefix            = "10.10.7.0/24"
subnet_jumpserver_prefix    = "10.10.3.0/24"
subnet_apim_prefix          = "10.10.5.0/24"
aks_name                    = "aks-dev"
node_pool_name              = "systempool"
kubernetes_version          = ""
keyvault_name               = "kv-sumstack-dev"
service_principal_name      = "sp-terraform-dev"
```

### Step 2: Initialize Terraform

```bash
terraform init
```

### Step 3: Plan Deployment

```bash
terraform plan -out=tfplan
```

### Step 4: Apply Infrastructure

```bash
terraform apply tfplan
```

### Step 5: Deploy ArgoCD (Post-AKS)

After AKS is deployed, apply ArgoCD:

```bash
cd modules/argocd
terraform init
terraform apply
```

### Step 6: Configure kubectl

```bash
az aks get-credentials --resource-group rg-dev-network --name aks-dev
```

### Step 7: Deploy Applications

Applications can be deployed via:
- **ArgoCD:** GitOps approach
- **kubectl:** Direct deployment
- **Helm:** Chart-based deployment

---

## Operational Procedures

### Accessing AKS Cluster

1. **Via Jump Server:**
   ```bash
   ssh adminuser@<jump-server-ip>
   az aks get-credentials --resource-group rg-dev-network --name aks-dev
   kubectl get nodes
   ```

2. **Via Azure Bastion (if configured):**
   - Connect through Azure Portal
   - Use Azure Bastion service

### Managing Secrets

1. **Add Secret to Key Vault:**
   ```bash
   az keyvault secret set --vault-name kv-sumstack-dev --name "secret-name" --value "secret-value"
   ```

2. **Update Container App Secret Reference:**
   - Update Terraform configuration
   - Run `terraform apply`

### Scaling Applications

1. **AKS Node Pool:**
   ```bash
   az aks nodepool scale --resource-group rg-dev-network --cluster-name aks-dev --name systempool --node-count 3
   ```

2. **Container Apps:**
   - Update `min_replicas` and `max_replicas` in Terraform
   - Apply changes

### Monitoring

1. **View Logs:**
   ```bash
   az monitor log-analytics query --workspace <workspace-id> --analytics-query "ContainerAppConsoleLogs | limit 50"
   ```

2. **Application Insights:**
   - Access via Azure Portal
   - View application metrics and traces

### Backup & Recovery

1. **Key Vault:**
   - Soft delete enabled (7 days)
   - Purge protection enabled
   - Manual backup recommended

2. **AKS Cluster:**
   - Use Velero for backup
   - Export resource definitions

---

## Troubleshooting

### Common Issues

#### 1. Application Gateway Health Probe Failures

**Symptoms:** Backend health shows as unhealthy

**Solution:**
- Check NSG rules allow GatewayManager traffic
- Verify backend service is running
- Check health probe configuration

#### 2. AKS Pod Cannot Pull from ACR

**Symptoms:** ImagePullBackOff errors

**Solution:**
- Verify managed identity has ACR pull role
- Check ACR network rules
- Verify pod identity configuration

#### 3. Container Apps Cannot Access Key Vault

**Symptoms:** Secrets not accessible

**Solution:**
- Verify managed identity has Key Vault permissions
- Check Key Vault network ACLs
- Verify RBAC role assignments

#### 4. NSG Blocking Traffic

**Symptoms:** Services cannot communicate

**Solution:**
- Review NSG rules and priorities
- Verify service tags are correct
- Check subnet associations

### Diagnostic Commands

```bash
# Check AKS nodes
kubectl get nodes -o wide

# Check pods
kubectl get pods --all-namespaces

# Check services
kubectl get svc --all-namespaces

# Check ingress
kubectl get ingress --all-namespaces

# View logs
kubectl logs <pod-name> -n <namespace>

# Check NSG rules
az network nsg rule list --resource-group rg-dev-network --nsg-name nsg-app
```

---

## Appendix

### A. Resource Naming Convention

| Resource Type | Pattern | Example |
|--------------|---------|---------|
| Resource Group | `rg-{environment}-{purpose}` | `rg-dev-network` |
| Virtual Network | `vnet-{environment}` | `vnet-dev` |
| Subnet | `subnet-{purpose}` | `subnet-app` |
| AKS Cluster | `aks-{environment}` | `aks-dev` |
| Key Vault | `kv-{project}-{environment}` | `kv-sumstack-dev` |
| Container Apps | `cae-{environment}` | `cae-dev` |

### B. Network CIDR Allocation

| Subnet | CIDR | Purpose | Capacity |
|--------|------|---------|----------|
| Jump Server | 10.10.3.0/24 | Management VMs | 251 hosts |
| App Gateway | 10.10.4.0/24 | Application Gateway | 251 hosts |
| APIM | 10.10.5.0/24 | API Management | 251 hosts |
| AKS | 10.10.6.0/24 | Kubernetes Cluster | 251 hosts |
| Database | 10.10.7.0/24 | SQL Databases | 251 hosts |
| Container Apps | 10.10.8.0/24 | Container Apps Env | 251 hosts |

### C. Managed Identity Mapping

| Service | Identity Name | Purpose |
|---------|---------------|---------|
| AKS Cluster | `{aks-name}-uami` | Cluster operations, ACR pull |
| App Gateway | `uami-appgw-agic` | AGIC operations |
| Container Apps | `{cae-name}-uami` | ACR pull, Key Vault access |

### D. Port Reference

| Service | Port | Protocol | Purpose |
|---------|------|----------|---------|
| SSH | 22 | TCP | Jump server access |
| HTTP | 80 | TCP | Application Gateway |
| HTTPS | 443 | TCP | Application Gateway (TLS) |
| SQL Server | 1433 | TCP | Database access |
| Kubernetes API | 443 | TCP | AKS cluster (private) |
| GatewayManager | 65200-65535 | TCP | App Gateway health |

### E. Terraform Module Structure

```
modules/
├── aks/              # AKS cluster module
├── appgateway/       # Application Gateway module
├── argocd/           # ArgoCD deployment module
├── container_apps/   # Container Apps module
├── Keyvault/         # Key Vault module
├── service_principal/# Service Principal module
└── vnet/             # Virtual Network module
```

### F. Key Contacts

- **Infrastructure Team:** infrastructure@sumstack.co
- **Security Team:** security@sumstack.co
- **DevOps Team:** devops@sumstack.co

### G. Change Management

- All infrastructure changes via Terraform
- Code review required for all changes
- Testing in dev environment before production
- Approval process for production deployments

---

## Revision History

| Version | Date | Author | Changes |
|---------|------|--------|---------|
| 1.0 | 2024 | Infrastructure Team | Initial documentation |

---

**Document Status:** ✅ Complete  
**Last Review Date:** 2024  
**Next Review Date:** 2025

