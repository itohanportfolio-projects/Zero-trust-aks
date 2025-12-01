<<<<<<< HEAD
# Sumstack Azure Infrastructure as Code

This repository contains Terraform infrastructure as code for the Sumstack Azure infrastructure, implementing a production-ready, zero-trust security model with hybrid container orchestration (AKS and Container Apps).

## 📋 Overview

This infrastructure provides:

- **Azure Kubernetes Service (AKS)** - Private cluster with RBAC enabled
- **Azure Container Apps** - Serverless container platform with zero trust
- **Application Gateway** - WAF-enabled load balancer with TLS termination
- **Virtual Network** - Secure network segmentation with NSG rules
- **Azure Key Vault** - Centralized secrets management with RBAC
- **ArgoCD** - GitOps-based continuous deployment
- **Monitoring & Logging** - Application Insights and Log Analytics

## 🏗️ Architecture

For detailed architecture documentation and diagrams, see:

- **[INFRASTRUCTURE.md](./INFRASTRUCTURE.md)** - Complete infrastructure documentation
- **[ARCHITECTURE_DIAGRAMS.md](./ARCHITECTURE_DIAGRAMS.md)** - Visual architecture diagrams

### Quick Architecture Overview

```
Internet → Application Gateway (WAF) → AKS/Container Apps → Database (Private)
                ↓
         Key Vault (Secrets)
                ↓
         Container Registry (Images)
```

## 🚀 Getting Started

### Prerequisites

- Azure CLI (`az`) installed and configured
- Terraform >= 1.11.3
- kubectl for Kubernetes management
- Helm for ArgoCD deployment
- Azure subscription with appropriate permissions

### Quick Start

1. **Clone the repository**
   ```bash
   git clone <repository-url>
   cd Sumstack.Infra.Dev
   ```

2. **Configure variables**
   Create `terraform.tfvars` with your configuration:
   ```hcl
   resource_group_name = "rg-dev-network"
   location = "West Europe"
   # ... other variables
   ```

3. **Initialize Terraform**
   ```bash
   terraform init
   ```

4. **Plan and Apply**
   ```bash
   terraform plan -out=tfplan
   terraform apply tfplan
   ```

For detailed deployment instructions, see [INFRASTRUCTURE.md](./INFRASTRUCTURE.md#deployment-guide).

## 📁 Project Structure

```
.
├── main.tf                    # Main infrastructure configuration
├── variables.tf               # Variable definitions
├── provider.tf                # Provider configuration
├── modules/
│   ├── aks/                   # AKS cluster module
│   ├── appgateway/            # Application Gateway module
│   ├── container_apps/        # Container Apps module (zero trust)
│   ├── vnet/                  # Virtual Network module
│   ├── Keyvault/              # Key Vault module
│   ├── argocd/                # ArgoCD deployment module
│   └── service_principal/     # Service Principal module
├── INFRASTRUCTURE.md          # Complete infrastructure documentation
├── ARCHITECTURE_DIAGRAMS.md   # Visual architecture diagrams
└── README.md                  # This file
```

## 🔒 Security Features

This infrastructure implements **Zero Trust Security** principles:

- ✅ Network isolation with VNet and NSG rules
- ✅ Private endpoints for all services
- ✅ Managed identities (no passwords)
- ✅ Key Vault with RBAC for secrets
- ✅ TLS/HTTPS enforcement
- ✅ Web Application Firewall (WAF)
- ✅ Audit logging and monitoring
- ✅ Least privilege access control

See [INFRASTRUCTURE.md](./INFRASTRUCTURE.md#zero-trust-implementation) for detailed security documentation.

## 📚 Documentation

- **[INFRASTRUCTURE.md](./INFRASTRUCTURE.md)** - Complete infrastructure documentation including:
  - Architecture overview
  - Network architecture
  - Security architecture
  - Component details
  - Deployment guide
  - Operational procedures
  - Troubleshooting

- **[ARCHITECTURE_DIAGRAMS.md](./ARCHITECTURE_DIAGRAMS.md)** - Visual diagrams including:
  - Complete infrastructure overview
  - Network security architecture
  - Zero trust security flow
  - Container deployment architecture
  - Data flow diagrams
  - Identity & access management
  - Monitoring & logging architecture

## 🛠️ Modules

### AKS Module
Deploys a private AKS cluster with RBAC, managed identity, and auto-scaling.

### Container Apps Module
Production-ready Container Apps environment with zero trust security, internal load balancer, and Key Vault integration.

### Application Gateway Module
WAF-enabled Application Gateway with TLS termination and backend routing.

### VNet Module
Virtual Network with multiple subnets and NSG rules for network segmentation.

### Key Vault Module
Key Vault with RBAC mode, soft delete, and purge protection.

### ArgoCD Module
GitOps controller for Kubernetes deployments.

## 🔧 Maintenance

### Updating Infrastructure

1. Modify Terraform files
2. Run `terraform plan` to review changes
3. Apply with `terraform apply`

### Accessing Resources

- **AKS Cluster**: Via jump server or Azure Bastion
- **Key Vault**: Via Azure Portal or Azure CLI (with proper permissions)
- **Container Apps**: Via Azure Portal or Azure CLI

## 📞 Support

For issues or questions:
- Infrastructure Team: infrastructure@sumstack.co
- Security Team: security@sumstack.co
- DevOps Team: devops@sumstack.co

## 📄 License

[Add your license information here]

---

**Note:** This infrastructure is designed for production use with zero trust security principles. Always review and test changes in a development environment before applying to production.

# Notes on ingress
✅ So Even Though Your Ingress Annotation Says:
nginx.ingress.kubernetes.io/backend-protocol: "HTTP"
It still accepts HTTPS traffic at the edge (the Ingress Controller), because the Ingress spec.tls is defined. That TLS part is handled before the traffic is passed to your service.

🔄 Flow Summary:
Browser (HTTPS)
   |
   |  <-- TLS termination (with your certificate in tls-secret)
   v
Ingress Controller (NGINX)
   |
   |  <-- forwards decrypted HTTP traffic
   v
Service (port 80)
   |
   v
Pod (container port 8080)
🧠 Key Points:
The tls: block in your Ingress tells NGINX to listen on port 443 and decrypt HTTPS using your cert.

The nginx.ingress.kubernetes.io/backend-protocol: "HTTP" just tells NGINX how to talk to the backend service (not the client).

If you wanted to send HTTPS all the way through (TLS passthrough), your app must also support HTTPS, and you’d use "HTTPS" as the backend protocol.

✅ Conclusion:
Yes — even if the Ingress forwards traffic over HTTP, it can still terminate HTTPS at the edge. That’s how most setups are done in Kubernetes unless end-to-end TLS is required.

Let me know if you'd like a visual diagram to clarify this even further.

#create appgateway via portal 
To create an Azure Application Gateway with AKS and NGINX integration (supporting your HTTP/HTTPS Ingress scenario) via the Azure Portal, follow these steps carefully:

✅ 1. Prerequisites
Make sure you have the following ready:

AKS cluster already deployed.

NGINX Ingress controller deployed in AKS.

A public IP for the Application Gateway.

A certificate (PFX) if you want to enable HTTPS.

🧭 2. Create Application Gateway in Azure Portal
Go to Azure Portal → Search for “Application Gateway” → Click Create.

Basics Tab

Subscription: ✅ Select correct one.

Resource Group: rg-dev-network (or your own).

Application Gateway Name: app-gateway-dev.

Region: West Europe.

Tier: Standard_v2 (important for autoscaling and WAF).

Enable autoscaling if desired, or set capacity manually (e.g., 2).

Frontend Tab

Choose Public.

Assign a new or existing Public IP Address (e.g., appgw-pip).

Backend Tab

Click Add backend pool:

Name: e.g., aks-backend

Backend targets: Add by IP address or FQDN

Use the internal IP of your NGINX Ingress controller (Get via kubectl get svc -n ingress-nginx)
Example: 10.0.0.10

Click Add.

Routing Tab

Listener:

Name: https-listener (or http-listener if skipping TLS)

Protocol: HTTPS (or HTTP)

Port: 443 (or 80)

Upload your certificate if using HTTPS (must be PFX format)

Rule:

Add new rule:

Name: rule1

Type: Basic

Listener: Choose the one you just created.

Backend target: Use the aks-backend pool.

HTTP setting:

Backend port: 80

Protocol: HTTP (if your ingress controller listens on port 80)

Enable cookie-based affinity: No

Connection draining: Optional

Tags → Optional

Review + Create → ✅ Validate and click Create.

🔄 3. Point DNS to Application Gateway
After deployment:

Get the public IP of the App Gateway.

Point your domains (e.g., auth.services.dev.com) to this IP via your DNS provider (or use Azure DNS).

📌 Notes
If your NGINX ingress controller listens on HTTP port 80, use HTTP backend settings.

If your ingress controller supports HTTPS (TLS termination), set backend protocol to HTTPS and adjust the listener accordingly.

The App Gateway is L7 (application layer) — it acts like a reverse proxy with SSL offloading and routing capabilities.


The Application Gateway Manager (also known as GatewayManager) is a Microsoft-managed service that performs critical health monitoring, management, and control plane operations for Azure Application Gateway (especially v2 SKU). It is not optional — your NSG and subnet must allow inbound traffic from GatewayManager to ensure the gateway functions correctly.

✅ Purpose of GatewayManager
Here's what GatewayManager is responsible for:

Function	Description
Health Probes	Continuously checks the health of backend pool members (VMs, containers, etc.).
Instance Communication	Manages communication between the App Gateway's frontends, backends, and WAF.
Configuration Push	Delivers configuration changes from Azure Resource Manager to App Gateway.
Scaling & Maintenance	Performs auto-scaling and platform updates safely and reliably.
TLS Certificate Updates	Pushes new certificates for SSL termination or custom domains.

🔒 Why It Must Be Allowed in NSG
If your NSG blocks GatewayManager, you'll get errors like:

ApplicationGatewaySubnetInboundTrafficBlockedByNetworkSecurityGroup

App Gateway stuck in Updating or Failed state

Backend health showing as Unknown or Unhealthy

TLS listener setup fails silently

if tls is enabled and backed protocol is https, does it mean my service must be 443?

✅ What TLS in Ingress Actually Means
When you enable TLS in an Ingress:

yaml
Copy
Edit
spec:
  tls:
    - hosts:
        - example.com
      secretName: tls-secret
You're telling the Ingress Controller (NGINX) to:

Listen on port 443

Terminate HTTPS (i.e., decrypt TLS)

Then forward the unencrypted traffic to your backend service

By default, after termination, traffic is forwarded to the backend over HTTP (port 80).

🧠 When Do You Use nginx.ingress.kubernetes.io/backend-protocol: "HTTPS"?
If your backend service (your app) is itself configured to listen on HTTPS, then you must:

Use this annotation:

yaml
Copy
Edit
nginx.ingress.kubernetes.io/backend-protocol: "HTTPS"
And ensure your Kubernetes Service forwards to port 443 on your app's pod:

yaml
Copy
Edit
ports:
  - port: 443
    targetPort: 443
But again — this is only needed if your app itself is serving HTTPS.

🔁 Typical Scenarios:
Ingress TLS	Backend Protocol	App Port	Comment
Enabled	HTTP (default)	80	✅ Common and simplest
Enabled	HTTPS	443	✅ Only if your app serves HTTPS
Disabled	HTTP	80	✅ Default case
Disabled	HTTPS	443	❌ Rare, usually misconfigured

✅ Best Practice:
Let Ingress handle TLS termination, and keep your service backend on port 80 with plain HTTP. This simplifies your app and reduces TLS management overhead.

🔧 Example (Recommended Setup):
yaml
Copy
Edit
apiVersion: networking.k8s.io/v1
kind: Ingress
metadata:
  name: my-app
  annotations:
    nginx.ingress.kubernetes.io/ssl-redirect: "true"
spec:
  tls:
    - hosts:
        - myapp.example.com
      secretName: tls-secret
  rules:
    - host: myapp.example.com
      http:
        paths:
          - path: /
            pathType: Prefix
            backend:
              service:
                name: my-app-service
                port:
                  number: 80
✔️ Ingress handles HTTPS
✔️ Backend remains simple HTTP (port 80)
✔️ No need for backend-protocol annotation unless backend uses HTTPS














=======
# Zero-trust-aks
This project creates a private AKS cluster in a secure environment , configuring network security policies and terraform modules for each component
>>>>>>> 811ae1c9d66d246dcab55c330d509c652aa5e9a4
