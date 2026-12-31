# High-level design (HLD)

TradeOps 360 is an original, synthetic portfolio reference. It illustrates application release engineering, not a real client's trading architecture or a real order-routing system.

## Business flow

```mermaid
flowchart LR
  Client["Synthetic client"] --> API["Trade API"]
  API --> Risk["Risk service: demo limits"]
  Risk --> API
  API --> Report["Reporting: bounded event store"]
  API --> Result["Simulated accept/reject"]
  Report --> EOD["Business sign-off → snapshot"]
  EOD -. Future extension .-> Overnight["Durable downstream processing"]
```

Intraday: submit a synthetic trade and obtain a deterministic policy decision. Reporting records the decision idempotently using the supplied UUID. EOD: an explicit simulated sign-off permits a summary snapshot. Actual durable overnight batch jobs, financial integrations and electronic order execution are out of scope.

## Azure HLD

```mermaid
flowchart TD
  Dev["Developer / pull request"] --> CI["GitHub Actions: Gitleaks, Maven, CodeQL, Trivy, ZAP"]
  CI --> Gate["SonarQube quality gate"]
  Gate --> Build["OCI build + Trivy + SBOM"]
  Build --> Sign["Cosign keyless signing"]
  Sign --> ACR["Shared Azure Container Registry"]
  GH["GitHub OIDC"] --> Entra["Entra workload federation"]
  Entra --> TF["Plan / protected apply"]
  TF --> State["Azure Blob state: per environment"]
  TF --> AKS
  ACR -->|"AcrPull / signed image digests"| AKS
  subgraph AKS["AKS environment — VNet / subnet / Azure CNI overlay"]
    Trade["Trade service"]
    Risk["Risk service"]
    Report["Reporting service"]
    Trade --> Risk
    Trade --> Report
    Prom["Prometheus"] --> Trade
    Prom --> Risk
    Prom --> Report
    Graf["Grafana"] --> Prom
  end
  AKS --> Logs["Azure Monitor / Log Analytics"]
  AKS -. "Optional identity / CSI" .-> KV["Azure Key Vault"]
```

Development, QA, UAT and production-labelled lab each have a separate Terraform root, storage container, scoped federated identities and resource group. Only deploy dev initially to avoid costs. ACR is shared to promote the same image digest; isolated subscriptions and private endpoints are production hardening.

## Infrastructure and application delivery

```mermaid
flowchart LR
  PR["PR → static validation"] --> Main["Protected main"]
  Main --> Plan["OIDC read-only plan"]
  Plan --> Review["Review resource action set"]
  Review --> Approval["Protected infra environment"]
  Approval --> Replan["Replan; refuse deletes / changed action set"]
  Replan --> Apply["Apply exact local plan"]
  Main --> Build["Reusable CI + tests + SCA + DAST"]
  Build --> Sonar["Sonar gate"]
  Sonar --> Publish["Scan all images; sign and push"]
  Publish --> Release["Immutable manifest of 3 SHA256 digests"]
  Release --> Dev["Dev"]
  Dev --> QA["QA"]
  QA --> UAT["UAT"]
  UAT --> Prod["Production-labelled lab"]
```

The deployment workflow accepts a successful release run ID and target environment, verifies its signed digests, and uses Helm with readiness checks. Dev/QA/UAT smoke-test and passively scan the isolated endpoint; a production approver must verify successful UAT evidence. Argo CD is an alternative GitOps route, not a concurrent deployment controller.

## Design decisions / tradeoffs

| Decision | Rationale / limit |
|---|---|
| Public reference project | No client information, real credentials or generated Terraform plans included. |
| Shared ACR | Demonstrates build-once/promote-same-digest; no ACR admin user. |
| Public AKS API, private ClusterIP services | Entra authentication plus mandatory explicit runner/admin IP allowlist. Private AKS requires trusted network runners and private endpoints. |
| Reporting singleton in-memory | Idempotent event example; data lost on restart. Replace with transactional durable store before scaling. |
| Prometheus/Grafana in-cluster | Portable practice; Azure Managed Prometheus/Grafana is an optional managed alternative. |
| Environment protection | Configured by repository admin before cloud actions; manual dispatch is not a substitute for review. |
