# Low-level design (LLD)
## Terraform hierarchy

```mermaid
flowchart TD
  Boot["bootstrap root: local state"] --> RG["resource-group module"]
  Boot --> ACR["acr module"]
  Boot --> ID["identity module"]
  Boot --> Store["State account + container per environment"]
  Env["Environment root: dev / qa / uat / prod"] --> Platform["platform parent"]
  Platform --> Network["network"]
  Platform --> AKS["aks"]
  Platform --> Monitor["monitoring"]
  Platform --> Vault["key-vault"]
  Platform --> ID
  Platform --> RBAC["Scoped role assignments"]
```

All child modules have versions, variables, main and outputs. The bootstrap separately creates the empty resource groups and shared registry/storage. The environment parent creates VNet, subnet/NSG, AKS user-assigned control plane identity and RBAC, Log Analytics, Key Vault and optional workload identity federation. Root state is isolated through one Blob container per environment, with locking and Azure AD authentication. Do not commit state or live variables.

## Network addressing

| Environment | VNet | AKS subnet |
|---|---|---|
| dev | 10.10.0.0/16 | 10.10.1.0/24 |
| qa | 10.20.0.0/16 | 10.20.1.0/24 |
| uat | 10.30.0.0/16 | 10.30.1.0/24 |
| prod | 10.40.0.0/16 | 10.40.1.0/24 |

Overlay pod CIDR 10.244.0.0/16 and service CIDR 10.250.0.0/16 are reused in independently isolated clusters; redesign before peering or multi-cluster connectivity. Public API endpoint requires Entra identity and explicit trusted runner/admin egress CIDRs. State storage uses a deny-default firewall with an explicit operator/runner IP allowlist. Application services use ClusterIP. NetworkPolicies isolate service ingress; outbound controls are a future hardening task. Secret vault denies public data access by default; no secrets or private endpoints are seeded, so vault data-plane access is **not** demonstrated.

## Service contracts

| Service | API | Behavior |
|---|---|---|
| trade-service | POST /api/trades | Validate UUID, symbol, side, positive quantity, bounded decimal price; call risk and report; return decision |
| risk-service | POST /internal/risk/evaluate | Demo quantity and notional threshold; no financial models |
| reporting-service | POST /internal/reports/events | Bounded idempotency with collision detection, 409 on changed payload, 503 on full store |
| trade-service | GET /api/reports/summary | Pass through reporting aggregate |
| trade-service | POST /api/reports/eod | Require simulated `businessSignedOff=true`; return a snapshot |
| all services | /actuator/health, /actuator/prometheus | Probe status and Prometheus metrics |

Trade and risk are horizontally scalable stateless services (HPA minimum 2); reporting is a single replica with Recreate because its state is volatile. Split durable event persistence before real HA. HTTP calls use bounded timeout; client should retry transient 503 with same UUID. No customer data, no real executions, no public API security gateway. Production needs authentication, authorization, TLS, persistence, messaging, audit, DR, data retention and load testing.

## Identity boundary

| Identity | Scope |
|---|---|
| plan-ENV | Reader on its resource group / ACR / storage account + Blob Data Contributor on its own state container for lock/read |
| infra-ENV | Contributor and RBAC Administrator on its dedicated resource group, ACR scoped RBAC admin, state container contributor |
| release | ACR reader/push, GitHub OIDC subject restricted to release environment |
| deploy-ENV | Cluster User Role, namespace-scoped AKS RBAC Writer and ACR read/pull for signatures |
| AKS | Control plane user-assigned identity with Network Contributor; kubelet AcrPull |
| Workload identity | Federated trade-service service account and vault Secret User; optional, no secret read in app |

Keep bootstrap operator's permissions JIT and sandbox-scoped. For actual enterprises, use a separate security-admin pipeline and conditional RBAC role delegations. Terraform workflows require pre-registered providers.
