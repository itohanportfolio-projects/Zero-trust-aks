# Architecture Diagrams
## Sumstack Azure Infrastructure - Visual Reference

This document provides detailed visual architecture diagrams for the Sumstack Azure infrastructure.

---

## 1. Complete Infrastructure Overview

```mermaid
graph TB
    subgraph "Internet & Users"
        Internet[Internet]
        Users[End Users]
        Developers[Developers]
    end
    
    subgraph "Azure DNS"
        PublicDNS[Public DNS Zone<br/>sumstack.co]
        PrivateDNS[Private DNS Zone<br/>sumstack.internal]
    end
    
    subgraph "Azure Application Gateway Layer"
        PIP[Public IP<br/>Standard SKU]
        AppGW[Application Gateway v2<br/>Standard_v2<br/>WAF Enabled<br/>Zone 1]
    end
    
    subgraph "Azure Virtual Network - 10.10.0.0/16"
        direction TB
        
        subgraph "Subnet: Jump Server (10.10.3.0/24)"
            JS[Jump Server<br/>Ubuntu 22.04<br/>Standard_B2s]
            JSPIP[Jump Server Public IP]
        end
        
        subgraph "Subnet: App Gateway (10.10.4.0/24)"
            AppGWSubnet[Application Gateway<br/>Infrastructure]
        end
        
        subgraph "Subnet: APIM (10.10.5.0/24)"
            APIM[Azure API Management<br/>Internal]
        end
        
        subgraph "Subnet: AKS (10.10.6.0/24)"
            AKSInfra[AKS Cluster<br/>Private Cluster<br/>RBAC Enabled]
        end
        
        subgraph "Subnet: Container Apps (10.10.8.0/24)"
            CAEnv[Container Apps Environment<br/>Internal Load Balancer]
        end
        
        subgraph "Subnet: Database (10.10.7.0/24)"
            SQL[Azure SQL Database<br/>Private Endpoint]
        end
    end
    
    subgraph "AKS Cluster - Kubernetes"
        direction TB
        Ingress[NGINX Ingress Controller<br/>AGIC Integration]
        AuthSvc[Auth Service<br/>Deployment + Service]
        ProductSvc[Product Service<br/>Deployment + Service]
        ArgoCD[ArgoCD<br/>GitOps Controller]
        Dapr[Dapr Sidecars<br/>Service Mesh]
    end
    
    subgraph "Container Apps"
        AuthCA[Auth Service<br/>Container App]
        ProductCA[Product Service<br/>Container App]
    end
    
    subgraph "Azure Managed Services"
        KV[Azure Key Vault<br/>RBAC Mode<br/>Secrets Management]
        ACR[Azure Container Registry<br/>sumstackco.azurecr.io]
        LAW[Log Analytics Workspace<br/>Centralized Logging]
        AI[Application Insights<br/>Monitoring & Analytics]
    end
    
    subgraph "Identity & Access"
        AKSMI[AKS Managed Identity]
        CAMI[Container Apps<br/>Managed Identity]
        AppGWMI[App Gateway<br/>Managed Identity]
        SP[Service Principal<br/>Terraform]
    end
    
    %% User Flow
    Users -->|HTTPS| Internet
    Internet -->|DNS Query| PublicDNS
    PublicDNS -->|Resolve| PIP
    PIP -->|HTTPS:443| AppGW
    
    %% App Gateway Routing
    AppGW -->|HTTP:80| Ingress
    AppGW -->|HTTPS:443| AuthCA
    AppGW -->|HTTPS:443| ProductCA
    AppGW -->|HTTPS:443| APIM
    
    %% AKS Flow
    Ingress -->|Internal| AuthSvc
    Ingress -->|Internal| ProductSvc
    AuthSvc -->|Dapr| Dapr
    ProductSvc -->|Dapr| Dapr
    
    %% Data Access
    AuthSvc -->|Private Endpoint| SQL
    ProductSvc -->|Private Endpoint| SQL
    AuthCA -->|Private Endpoint| SQL
    ProductCA -->|Private Endpoint| SQL
    
    %% Container Registry Access
    AKSInfra -->|Managed Identity| ACR
    CAEnv -->|Managed Identity| ACR
    
    %% Secrets Access
    AKSInfra -->|Managed Identity| KV
    CAEnv -->|Managed Identity| KV
    
    %% Monitoring
    AKSInfra -.->|Logs| LAW
    CAEnv -.->|Logs| LAW
    AuthSvc -.->|Metrics| AI
    ProductSvc -.->|Metrics| AI
    
    %% GitOps
    Developers -->|Git Push| ArgoCD
    ArgoCD -->|Deploy| AKSInfra
    
    %% Management Access
    Developers -->|SSH| JS
    JS -->|kubectl| AKSInfra
    
    %% Identity Connections
    AKSInfra --> AKSMI
    CAEnv --> CAMI
    AppGW --> AppGWMI
    SP --> KV
    
    style Users fill:#e1f5ff
    style AppGW fill:#ffeb3b
    style AKSInfra fill:#4caf50
    style CAEnv fill:#2196f3
    style KV fill:#f44336
    style SQL fill:#9c27b0
    style ACR fill:#ff9800
```

---

## 2. Network Security Architecture

```mermaid
graph TB
    subgraph "Internet"
        Internet[Internet Traffic]
    end
    
    subgraph "Azure Application Gateway - Perimeter Security"
        WAF[Web Application Firewall<br/>OWASP Rules<br/>DDoS Protection]
        SSLTerm[SSL/TLS Termination<br/>Certificate Management]
        Routing[Path-Based Routing<br/>Load Balancing]
    end
    
    subgraph "Virtual Network - 10.10.0.0/16"
        direction TB
        
        subgraph "Network Security Groups"
            NSGAppGW[NSG: App Gateway<br/>Allow GatewayManager<br/>Allow VNet 80/443]
            NSGAKS[NSG: AKS<br/>Allow Internal 80/443<br/>Allow AppGW → App]
            NSGDB[NSG: Database<br/>Allow App → DB 1433]
            NSGJump[NSG: Jump Server<br/>Allow SSH from Bastion]
            NSGCA[NSG: Container Apps<br/>Allow AppGW → CA]
        end
        
        subgraph "Subnets with NSG Protection"
            SubnetAppGW[Subnet: App Gateway<br/>10.10.4.0/24]
            SubnetAKS[Subnet: AKS<br/>10.10.6.0/24]
            SubnetDB[Subnet: Database<br/>10.10.7.0/24]
            SubnetCA[Subnet: Container Apps<br/>10.10.8.0/24]
            SubnetJump[Subnet: Jump Server<br/>10.10.3.0/24]
        end
    end
    
    subgraph "Private Endpoints & Internal Services"
        PrivateEndpoint[Private Endpoints<br/>No Public Access]
        InternalLB[Internal Load Balancers<br/>VNet Only]
    end
    
    subgraph "Identity-Based Access"
        MI[Managed Identities<br/>No Passwords]
        RBAC[Azure RBAC<br/>Least Privilege]
    end
    
    Internet -->|HTTPS Only| WAF
    WAF -->|Filtered Traffic| SSLTerm
    SSLTerm -->|Decrypted| Routing
    
    Routing -->|Protected by NSG| SubnetAppGW
    SubnetAppGW -->|NSG Rules| NSGAppGW
    SubnetAKS -->|NSG Rules| NSGAKS
    SubnetDB -->|NSG Rules| NSGDB
    SubnetCA -->|NSG Rules| NSGCA
    SubnetJump -->|NSG Rules| NSGJump
    
    SubnetAKS -->|Private Endpoint| PrivateEndpoint
    SubnetCA -->|Private Endpoint| PrivateEndpoint
    SubnetCA -->|Internal LB| InternalLB
    
    MI -->|Authenticate| RBAC
    RBAC -->|Authorize| PrivateEndpoint
    
    style WAF fill:#ffeb3b
    style NSGAppGW fill:#ff9800
    style NSGAKS fill:#4caf50
    style NSGDB fill:#9c27b0
    style MI fill:#2196f3
    style PrivateEndpoint fill:#f44336
```

---

## 3. Zero Trust Security Flow

```mermaid
sequenceDiagram
    participant User
    participant AppGW as Application Gateway<br/>(WAF + TLS)
    participant NSG as Network Security Group
    participant AKS as AKS Cluster<br/>(Private)
    participant Pod as Application Pod
    participant MI as Managed Identity
    participant KV as Key Vault
    participant SQL as SQL Database<br/>(Private Endpoint)
    
    User->>AppGW: HTTPS Request
    AppGW->>AppGW: WAF Inspection
    AppGW->>AppGW: TLS Termination
    AppGW->>NSG: Check NSG Rules
    NSG-->>AppGW: Allow (if permitted)
    AppGW->>AKS: HTTP Request (Internal)
    AKS->>Pod: Route to Service
    Pod->>MI: Authenticate Request
    MI->>KV: Get Secret (Authenticated)
    KV-->>Pod: Return Secret
    Pod->>SQL: Database Query (Private Endpoint)
    SQL-->>Pod: Query Results
    Pod->>AKS: Response
    AKS->>AppGW: HTTP Response
    AppGW->>AppGW: TLS Encryption
    AppGW->>User: HTTPS Response
```

---

## 4. Container Deployment Architecture

```mermaid
graph LR
    subgraph "Source Control"
        Git[Git Repository<br/>Code + Manifests]
    end
    
    subgraph "CI/CD Pipeline"
        CI[CI Pipeline<br/>Build & Test]
        CD[CD Pipeline<br/>Deploy]
    end
    
    subgraph "Container Registry"
        ACR[Azure Container Registry<br/>sumstackco.azurecr.io]
        Image1[Auth Service Image<br/>v1.0.0]
        Image2[Product Service Image<br/>v1.0.0]
    end
    
    subgraph "Deployment Targets"
        AKS[AKS Cluster<br/>Kubernetes]
        CA[Container Apps<br/>Serverless]
    end
    
    subgraph "GitOps"
        ArgoCD[ArgoCD<br/>GitOps Controller]
        GitRepo[Git Repository<br/>K8s Manifests]
    end
    
    subgraph "Kubernetes Resources"
        AuthDeploy[Auth Deployment<br/>Replicas: 2]
        ProductDeploy[Product Deployment<br/>Replicas: 2]
        AuthSvc[Auth Service<br/>ClusterIP]
        ProductSvc[Product Service<br/>ClusterIP]
        Ingress[Ingress Resource<br/>NGINX]
    end
    
    subgraph "Container Apps Resources"
        AuthCA[Auth Container App<br/>Min: 2, Max: 10]
        ProductCA[Product Container App<br/>Min: 2, Max: 10]
    end
    
    Git -->|Push| CI
    CI -->|Build| ACR
    ACR -->|Store| Image1
    ACR -->|Store| Image2
    
    Git -->|GitOps| ArgoCD
    ArgoCD -->|Sync| AKS
    ArgoCD -->|Deploy| AuthDeploy
    ArgoCD -->|Deploy| ProductDeploy
    
    AuthDeploy -->|Pods| AuthSvc
    ProductDeploy -->|Pods| ProductSvc
    AuthSvc -->|Expose| Ingress
    ProductSvc -->|Expose| Ingress
    
    CD -->|Deploy| CA
    CA -->|Create| AuthCA
    CA -->|Create| ProductCA
    
    ACR -.->|Pull via MI| AKS
    ACR -.->|Pull via MI| CA
    
    style Git fill:#2196f3
    style ACR fill:#ff9800
    style AKS fill:#4caf50
    style CA fill:#2196f3
    style ArgoCD fill:#9c27b0
```

---

## 5. Data Flow Diagram

```mermaid
graph TD
    subgraph "External Request Flow"
        User[User/Client]
        DNS[DNS Resolution]
        PIP[Public IP]
        AppGW[Application Gateway]
    end
    
    subgraph "Request Routing"
        AppGW -->|Route /auth| AuthPath[Auth Path Rule]
        AppGW -->|Route /product| ProductPath[Product Path Rule]
        AppGW -->|Route /api| APIMPath[APIM Path Rule]
    end
    
    subgraph "AKS Services"
        AuthPath -->|Backend Pool| AKSBackend[AKS Backend<br/>NGINX Ingress]
        AKSBackend -->|Service| AuthPod[Auth Pods<br/>Replicas: 2]
        ProductPath -->|Backend Pool| AKSBackend
        AKSBackend -->|Service| ProductPod[Product Pods<br/>Replicas: 2]
    end
    
    subgraph "Container Apps Services"
        AuthPath -->|Backend Pool| CABackend[Container Apps<br/>Internal LB]
        CABackend -->|App| AuthCA[Auth Container App<br/>Replicas: 2-10]
        ProductPath -->|Backend Pool| CABackend
        CABackend -->|App| ProductCA[Product Container App<br/>Replicas: 2-10]
    end
    
    subgraph "Data Layer"
        AuthPod -->|Query| SQL[Azure SQL Database<br/>Private Endpoint]
        ProductPod -->|Query| SQL
        AuthCA -->|Query| SQL
        ProductCA -->|Query| SQL
    end
    
    subgraph "Secrets & Configuration"
        AuthPod -->|Get Secret| KV[Key Vault<br/>Managed Identity]
        ProductPod -->|Get Secret| KV
        AuthCA -->|Get Secret| KV
        ProductCA -->|Get Secret| KV
    end
    
    User -->|1. DNS Query| DNS
    DNS -->|2. IP Resolution| PIP
    PIP -->|3. HTTPS Request| AppGW
    AppGW -->|4. Route Decision| AuthPath
    AppGW -->|4. Route Decision| ProductPath
    AppGW -->|4. Route Decision| APIMPath
    
    style User fill:#e1f5ff
    style AppGW fill:#ffeb3b
    style SQL fill:#9c27b0
    style KV fill:#f44336
```

---

## 6. Identity & Access Management

```mermaid
graph TB
    subgraph "Azure Active Directory"
        AAD[Azure AD<br/>Identity Provider]
    end
    
    subgraph "Service Principals"
        SP[Terraform SP<br/>Infrastructure Management]
        CertSP[Cert Manager SP<br/>DNS Zone Contributor]
    end
    
    subgraph "Managed Identities"
        AKSMI[AKS Managed Identity<br/>User-Assigned]
        CAMI[Container Apps MI<br/>User-Assigned]
        AppGWMI[App Gateway MI<br/>User-Assigned]
    end
    
    subgraph "Role Assignments"
        Contributor[Contributor Role<br/>Subscription Level]
        AcrPull[AcrPull Role<br/>ACR Scope]
        KeyVaultSecrets[Key Vault Secrets User<br/>Key Vault Scope]
        NetworkContributor[Network Contributor<br/>VNet Scope]
        DNSContributor[DNS Zone Contributor<br/>DNS Zone Scope]
    end
    
    subgraph "Resources"
        AKS[AKS Cluster]
        CA[Container Apps]
        AppGW[Application Gateway]
        KV[Key Vault]
        ACR[Container Registry]
        VNet[Virtual Network]
        DNS[DNS Zone]
    end
    
    AAD -->|Authenticate| SP
    AAD -->|Authenticate| CertSP
    AAD -->|Authenticate| AKSMI
    AAD -->|Authenticate| CAMI
    AAD -->|Authenticate| AppGWMI
    
    SP -->|Assigned| Contributor
    SP -->|Assigned| KeyVaultSecrets
    
    AKSMI -->|Assigned| AcrPull
    AKSMI -->|Assigned| NetworkContributor
    AKSMI -->|Assigned| KeyVaultSecrets
    
    CAMI -->|Assigned| AcrPull
    CAMI -->|Assigned| KeyVaultSecrets
    
    AppGWMI -->|Assigned| Contributor
    AppGWMI -->|Assigned| NetworkContributor
    
    CertSP -->|Assigned| DNSContributor
    
    Contributor -->|Access| AKS
    Contributor -->|Access| CA
    Contributor -->|Access| AppGW
    AcrPull -->|Access| ACR
    KeyVaultSecrets -->|Access| KV
    NetworkContributor -->|Access| VNet
    DNSContributor -->|Access| DNS
    
    style AAD fill:#0078d4
    style SP fill:#ff9800
    style AKSMI fill:#4caf50
    style CAMI fill:#2196f3
    style AppGWMI fill:#ffeb3b
```

---

## 7. Monitoring & Logging Architecture

```mermaid
graph TB
    subgraph "Data Sources"
        AKS[AKS Cluster<br/>Container Logs]
        CA[Container Apps<br/>Application Logs]
        AppGW[Application Gateway<br/>Access Logs]
        KV[Key Vault<br/>Audit Logs]
    end
    
    subgraph "Collection Layer"
        LAW[Log Analytics Workspace<br/>Centralized Logging]
        AI[Application Insights<br/>Application Monitoring]
    end
    
    subgraph "Diagnostic Settings"
        AKSDiag[AKS Diagnostic Settings<br/>Container Logs<br/>Kube-Audit Logs]
        CADiag[Container Apps Diagnostic<br/>Console Logs<br/>System Logs]
        AppGWDiag[App Gateway Diagnostic<br/>Access Logs<br/>Performance Logs]
        KVDiag[Key Vault Diagnostic<br/>Audit Logs<br/>Access Logs]
    end
    
    subgraph "Analytics & Visualization"
        Queries[Log Queries<br/>KQL]
        Dashboards[Azure Dashboards<br/>Custom Views]
        Alerts[Azure Alerts<br/>Threshold-Based]
        Workbooks[Workbooks<br/>Interactive Reports]
    end
    
    subgraph "Actions"
        Email[Email Notifications]
        Webhook[Webhook Notifications]
        Runbook[Automation Runbooks]
    end
    
    AKS -->|Send Logs| AKSDiag
    CA -->|Send Logs| CADiag
    AppGW -->|Send Logs| AppGWDiag
    KV -->|Send Logs| KVDiag
    
    AKSDiag -->|Ingest| LAW
    CADiag -->|Ingest| LAW
    AppGWDiag -->|Ingest| LAW
    KVDiag -->|Ingest| LAW
    
    AKS -->|Send Metrics| AI
    CA -->|Send Metrics| AI
    
    LAW -->|Query| Queries
    LAW -->|Visualize| Dashboards
    AI -->|Query| Queries
    AI -->|Visualize| Dashboards
    
    Queries -->|Trigger| Alerts
    Alerts -->|Notify| Email
    Alerts -->|Trigger| Webhook
    Alerts -->|Execute| Runbook
    
    LAW -->|Create| Workbooks
    
    style LAW fill:#0078d4
    style AI fill:#68217a
    style Alerts fill:#ff9800
```

---

## 8. Disaster Recovery & High Availability

```mermaid
graph TB
    subgraph "Primary Region - West Europe"
        subgraph "Availability Zone 1"
            AppGW1[Application Gateway<br/>Zone 1]
            AKSNode1[AKS Node Pool<br/>Zone 1]
        end
        
        subgraph "Availability Zone 2"
            AppGW2[Application Gateway<br/>Zone 2]
            AKSNode2[AKS Node Pool<br/>Zone 2]
        end
        
        subgraph "Availability Zone 3"
            AppGW3[Application Gateway<br/>Zone 3]
            AKSNode3[AKS Node Pool<br/>Zone 3]
        end
        
        SQLPrimary[SQL Database<br/>Geo-Replication<br/>Primary]
    end
    
    subgraph "Secondary Region - North Europe"
        SQLSecondary[SQL Database<br/>Geo-Replication<br/>Secondary]
        BackupKV[Key Vault Backup<br/>Soft Delete Enabled]
    end
    
    subgraph "High Availability Features"
        LoadBalancer[Azure Load Balancer<br/>Standard SKU]
        AutoScale[Auto-Scaling<br/>1-10 Replicas]
        HealthProbes[Health Probes<br/>Liveness/Readiness]
    end
    
    subgraph "Backup & Recovery"
        TerraformState[Terraform State<br/>Backend Storage]
        KVBackup[Key Vault Secrets<br/>Export]
        AKSBackup[AKS Resources<br/>Velero/Export]
    end
    
    LoadBalancer -->|Distribute| AppGW1
    LoadBalancer -->|Distribute| AppGW2
    LoadBalancer -->|Distribute| AppGW3
    
    AutoScale -->|Scale Out| AKSNode1
    AutoScale -->|Scale Out| AKSNode2
    AutoScale -->|Scale Out| AKSNode3
    
    HealthProbes -->|Monitor| AppGW1
    HealthProbes -->|Monitor| AppGW2
    HealthProbes -->|Monitor| AppGW3
    
    SQLPrimary -.->|Replicate| SQLSecondary
    
    KVBackup -.->|Backup| BackupKV
    TerraformState -.->|Backup| BackupKV
    
    style SQLPrimary fill:#4caf50
    style SQLSecondary fill:#ff9800
    style LoadBalancer fill:#2196f3
    style AutoScale fill:#ffeb3b
```

---

## Legend

### Color Coding
- **Blue (#2196f3)**: Application Services
- **Green (#4caf50)**: Kubernetes/AKS
- **Yellow (#ffeb3b)**: Application Gateway/WAF
- **Red (#f44336)**: Security/Key Vault
- **Purple (#9c27b0)**: Database
- **Orange (#ff9800)**: Container Registry/External Services
- **Light Blue (#e1f5ff)**: Users/External

### Line Types
- **Solid Line**: Active data flow
- **Dashed Line**: Backup/replication flow
- **Dotted Line**: Management/control flow

---

**Note:** These diagrams are rendered using Mermaid syntax and can be viewed in:
- GitHub (native support)
- GitLab (native support)
- VS Code (with Mermaid extension)
- Markdown viewers with Mermaid support

