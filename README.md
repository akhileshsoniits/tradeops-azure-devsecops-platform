<div align="center">

# TradeOps 360

### Azure Cloud-Native DevSecOps Platform

**Terraform · GitHub Actions · Azure AKS · Spring Boot · DevSecOps · GitOps**

[![Reference project](https://img.shields.io/badge/portfolio-reference%20implementation-0078D4)](docs/architecture.md)
[![Application CI](https://github.com/akhileshsoniits/tradeops-azure-devsecops-platform/actions/workflows/application-ci.yml/badge.svg)](https://github.com/akhileshsoniits/tradeops-azure-devsecops-platform/actions/workflows/application-ci.yml)
[![Infrastructure CI](https://github.com/akhileshsoniits/tradeops-azure-devsecops-platform/actions/workflows/infrastructure-ci.yml/badge.svg)](https://github.com/akhileshsoniits/tradeops-azure-devsecops-platform/actions/workflows/infrastructure-ci.yml)
[![CodeQL](https://github.com/akhileshsoniits/tradeops-azure-devsecops-platform/actions/workflows/codeql.yml/badge.svg)](https://github.com/akhileshsoniits/tradeops-azure-devsecops-platform/actions/workflows/codeql.yml)
[![Sandbox](https://github.com/akhileshsoniits/tradeops-azure-devsecops-platform/actions/workflows/sandbox-ci.yml/badge.svg)](https://github.com/akhileshsoniits/tradeops-azure-devsecops-platform/actions/workflows/sandbox-ci.yml)
[![IaC](https://img.shields.io/badge/IaC-Terraform-7B42BC)](infrastructure/)
[![Cloud](https://img.shields.io/badge/cloud-Microsoft%20Azure-0078D4)](docs/deployment.md)
[![Security](https://img.shields.io/badge/security-DevSecOps-15803D)](docs/security.md)

**Portfolio owner: Akhilesh Soni | Senior Azure DevOps Consultant**

</div>

> **Scope and evidence:** Original synthetic financial-services lab/reference implementation prepared for hands-on learning. Not client code, not a trading system, not a claim of production deployment. Source, workflows and actual GitHub Actions run evidence are included. Disposable Kubernetes and monitoring have been tested with synthetic data; actual Azure deployment and external release setup still require authorized configuration. See [validation status](docs/validation.md).

## Business use case

A fictional workflow models intraday synthetic trade intake, bounded risk validation and idempotent reporting. An explicit simulated business sign-off enables an EOD snapshot. No real trading or customer information is used. The purpose is to learn the end-to-end release lifecycle from infrastructure to observable application.

## Architecture

```mermaid
flowchart TB
  Git["GitHub PR / protected main"] --> CI["Maven tests • Gitleaks • CodeQL • Trivy • ZAP"]
  CI --> Q["SonarQube quality gate"]
  Q --> OCI["Build • scan • SBOM • Cosign"]
  OCI --> ACR["Azure Container Registry"]
  Git --> TF["Terraform plan → review → approved apply"]
  TF --> AKS["AKS: Azure CNI / Entra RBAC"]
  TF --> State["Azure Blob state per environment"]
  ACR -->|"Verified SHA256 digests"| AKS
  subgraph Workloads["AKS workloads · ClusterIP"]
    API["Trade service"]
    Risk["Risk service"]
    Reporting["Reporting service"]
    API --> Risk
    API --> Reporting
  end
  AKS --> API
  API --> Prom["Prometheus metrics"]
  Risk --> Prom
  Reporting --> Prom
  Prom --> Grafana["Grafana"]
  AKS --> LA["Azure Monitor / Log Analytics"]
```

Detailed [HLD](docs/architecture.md) · [LLD](docs/lld.md) · [Security design](docs/security.md) · [Deployment runbook](docs/deployment.md)

## What this reference implements

| Area | Implementation |
|---|---|
| Application | Java 21 / Spring Boot 4.2.1, 3 independently containerized services, shared validated contracts, bounded idempotent synthetic reporting |
| Infrastructure | AzureRM Terraform parent-platform module; child modules for resource group, networking, AKS, ACR, identity, vault and Log Analytics; dev/qa/uat/prod state roots |
| CI / security | GitHub Actions: Maven/JaCoCo, Gitleaks, CodeQL, SonarQube gate, Checkov, Trivy, OWASP ZAP, SBOM and Cosign |
| CD / GitOps | OIDC, release-run verification, signed digest promotion, Helm atomic deployment, non-production smoke/DAST, optional Argo CD manual sync |
| Observability | Spring Actuator, Prometheus ServiceMonitor/alert rules, Grafana dashboard JSON, Azure Monitor logs |
| Governance | Scoped identity roles, no ACR admin account, non-root pods, namespace security, review gates and explicit cost cleanup |

## Verified disposable lab and live CI evidence

[GitHub Actions](https://github.com/akhileshsoniits/tradeops-azure-devsecops-platform/actions) shows real job conclusions. The standalone sandbox workflow deploys all three immutable images to a temporary kind Kubernetes cluster, tests the API, verifies live Prometheus scrapes, provisions the Grafana dashboard, and deletes the lab. It also runs a disposable SonarQube server and its actual quality gate. No Azure account is used by this workflow. The sandbox is not an AKS deployment; see [validation report](docs/validation.md) for exact results and remaining dependencies.

## Start locally first

```bash
git clone https://github.com/akhileshsoniits/tradeops-azure-devsecops-platform.git
cd tradeops-azure-devsecops-platform
mvn -B -ntp -f applications/pom.xml verify
docker compose up -d --build
python3 tests/smoke.py
docker compose down --volumes
```

No Azure subscription is required for this local test. Ports are bound to loopback. Use synthetic data only.

## Repository map

```text
.github/workflows/             CI, CodeQL, Terraform plan/apply, release, deploy
applications/                  Maven parent; shared contracts + 3 services + tests
infrastructure/
  bootstrap/                   Shared ACR, storage, resource groups, OIDC identities
  modules/                     Platform parent and 7 resource-focused child modules
  environments/{dev,qa,uat,prod}/
helm/tradeops/                 Secure deployments, services, HPA, policies, probes
gitops/                       Optional Argo CD application template
monitoring/                   Prometheus/Grafana configuration and dashboard
security/                     OpenAPI spec for ZAP
scripts/                      Release validation, plan guard, monitoring, cleanup
tests/                        Synthetic integration and tooling validation
docs/                         Architecture, runbooks, security, evidence and roadmap
```

## Release flow

1. Open a PR; require application and infrastructure validation + CodeQL.
2. Approve main; optionally plan/provision an authorized dev sandbox with OIDC.
3. Manually dispatch release. Tests, Gitleaks, Trivy, ZAP and SonarQube quality gate precede publication.
4. Scan all OCI images before push; generate SBOMs and sign immutable ACR image digests.
5. Use the release run ID to verify signatures and promote the *same digests* to provisioned environments.
6. Verify rollouts and non-prod smoke/DAST; review evidence before further promotion.
7. Observe metrics and logs, use approved rollback or cleanup.

**Do not dispatch cloud workflows until you complete the [deployment runbook](docs/deployment.md) and protected environments.** This public lab avoids publishing raw state/plans and uses a memory-only reporting store. Production requires additional architecture, security, verification and governance.

## Documentation

- [High-level architecture and application/infrastructure flows](docs/architecture.md)
- [Low-level design and identity matrix](docs/lld.md)
- [Step-by-step installation, environments and deployment](docs/deployment.md)
- [Security gates and stated limitations](docs/security.md)
- [Troubleshooting / interview notes](docs/troubleshooting.md)
- [Validation evidence](docs/validation.md)
- [Genuine future practice roadmap](docs/roadmap.md)
- [Controlled cleanup](scripts/cleanup.md)

[Back to Akhilesh Soni's professional portfolio](https://github.com/akhileshsoniits)
