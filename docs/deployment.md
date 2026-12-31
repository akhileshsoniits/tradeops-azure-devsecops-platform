# Deployment runbook (local first)
**All cloud steps are opt-in.** This is a synthetic learning lab. Resource provisioning may incur charges. Do not run with any production or employer subscription. The repository is public, as are workflow logs and certain artifacts; never upload real state, credentials, raw plans or business data.

## 1. Local application — zero Azure resources

Install JDK 21, Maven 3.9+, Docker Desktop (Mac Apple Silicon supported through multi-architecture base images) and Python 3.
```bash
mvn -B -ntp -f applications/pom.xml verify
docker compose up -d --build
python3 tests/smoke.py
docker compose logs --tail 50
docker compose down --volumes
```
Try only the local sandbox:
```bash
curl -s http://127.0.0.1:8080/actuator/health
curl -s http://127.0.0.1:8080/api/reports/summary
```

## 2. Bootstrap a dedicated Azure sandbox

Install Azure CLI, Terraform 1.14+, Helm 3/4, kubectl and kubelogin. Confirm subscription and quotas.
```bash
az login
az account show
az account set --subscription "$SANDBOX_SUBSCRIPTION_ID"
# Authorized subscription administrator must register required providers.
for provider in Microsoft.ContainerService Microsoft.ContainerRegistry Microsoft.Network Microsoft.ManagedIdentity Microsoft.Storage Microsoft.KeyVault Microsoft.OperationalInsights Microsoft.Insights Microsoft.PolicyInsights Microsoft.OperationsManagement Microsoft.Compute; do
  az provider register --namespace "$provider" --wait
done
cd infrastructure/bootstrap
cp terraform.tfvars.example terraform.tfvars
# Edit all replacement values; choose only ["dev"] initially.
terraform init
terraform fmt -recursive ../
terraform validate
terraform plan -out=bootstrap.tfplan
# Review scope, estimated costs and role assignments before explicit apply.
terraform apply bootstrap.tfplan
terraform output
```
Securely retain bootstrap local state and lock file (state private; lock files should be reviewed/committed when available). Allow Azure RBAC propagation; retry only after confirming authorized scopes. Use explicit Azure AD groups for AKS administrators. Storage uses Azure AD, separate per-environment containers, private blob ACLs, and a deny-by-default firewall. Set state_allowed_ips to the actual approved bootstrap/operator/runner public egress IPv4 addresses; never use the documentation IP. Confirm the runner can reach the storage endpoint (same-region Azure routing may require private networking). Provider registration may require admin.
**Bootstrap state is separate from environment remote state**, preserve it securely.

## 3. Configure protected GitHub environments

Manually create `release`, `sonar`, `plan-dev`, `infra-dev`, `deploy-dev` and equivalents only for environments enabled in bootstrap. Choose deployment branch main; require reviewers (do not allow self-review where supported) for infra/deploy/release. Protect main with PR, reviews and required CI/CodeQL checks. Do not dispatch cloud workflows unless these controls are actually configured. Repository settings and federated IDs must match. GitHub OIDC subject depends on **exact** environment names. Entra client ID, tenant ID, subscription ID are identifiers; do not use any client secret.

| GitHub environment | Variables | Secrets |
|---|---|---|
| plan-ENV, infra-ENV | AZURE_CLIENT_ID (matching output), AZURE_TENANT_ID, AZURE_SUBSCRIPTION_ID, STATE_ACCOUNT, ACR_NAME, NAME_SUFFIX, AKS_ADMIN_GROUP_IDS_JSON, DEPLOY_PRINCIPAL_ID, AKS_AUTHORIZED_IP_RANGES_JSON | None |
| release | Azure identifiers, ACR_NAME, SONAR_HOST_URL | SONAR_TOKEN |
| deploy-ENV | Azure identifiers, ACR_NAME | None |
| sonar | SONAR_HOST_URL | SONAR_TOKEN |

Set repository variable `AZURE_RUNNER_LABEL` to a dedicated, trusted runner label with allowlisted egress; do not run untrusted public PRs on that runner. Ordinary shared hosted runners have changing egress and may not be able to access this lab. Set `AKS_AUTHORIZED_IP_RANGES_JSON` to the actual non-empty trusted administrator and deployment/plan runner IPv4 CIDRs (each /24 or narrower). Use `AKS_ADMIN_GROUP_IDS_JSON` as JSON array of real Entra object IDs, and `DEPLOY_PRINCIPAL_ID` from bootstrap output for that environment. `NAME_SUFFIX` is a unique 4–8 lowercase alphanumeric vault suffix. Set identical TF vars in plan/apply envs. For remote state use one container per target. For actual deployments pin action refs/base image digests, review dependencies, and configure runner network restrictions; demo uses reviewed version tags.

## 4. Provision dev platform
Dispatch **Infrastructure plan and approved apply** with target dev and apply_changes=false. Review resource action summary. For applying dispatch again with apply_changes=true, verify fresh plan then approve protected environment. Plan binary and raw JSON stay ephemeral; only action set digest is compared on replan, **not attribute-level equality**. Use secure private plan review with exact stored plan for enterprise use. Destructive changes including replacement are blocked in automation.
Admin initializes namespace once (must be a configured Entra admin, **not** deployment identity):
```bash
az aks get-credentials -g rg-tradeops-dev -n tradeops-dev-aks --overwrite-existing
kubelogin convert-kubeconfig -l azurecli
kubectl apply -f helm/namespace.yaml
```
AKS provisioning, provider version compatibility and quotas must be verified. The public AKS API is allowlisted and uses Entra authentication; the Basic registry has a public authenticated endpoint. Use trusted runner egress and private endpoints for enterprise private clusters. Key Vault public access is disabled; add an approved private endpoint and DNS before using its data plane.

## 5. Run release / promote
1. Set up an accessible, authorized SonarQube server/project and token, configure quality gate (including coverage and security policy), restrict access. Use dedicated server or secured runner, never expose token in repo. Run Sonar workflow alone for troubleshooting.
2. Dispatch **Build scan sign publish** on main. Reusable CI, unit tests, Gitleaks, Trivy and ZAP pass; mandatory SonarQube quality gate then validates. Build images, scan *all*, push each, sign digests, record release manifest + SBOM. No release exists until the workflow succeeds.
3. Copy successful run ID. Dispatch **Promote verified release to AKS**, dev target; workflow checks release run, manifest, signatures and image digests. It installs Helm and verifies rollout; non-prod smoke/DAST scans only the port-forwarded synthetic app.
4. Promote same successful release run ID through QA/UAT when each environment exists; review test and ZAP evidence. For prod-labelled lab only proceed after UAT gates and designated approval. Same ACR digests, no re-build. GitHub Environment rules are external settings, not automatically enforced here.
5. If a non-prod smoke or DAST gate fails after successful Helm rollout, investigate; roll back after checking prior release, using `helm -n tradeops history tradeops` then `helm -n tradeops rollback tradeops <REVISION> --wait` (not across incompatible data schema). Reporting data is volatile. Helm --atomic handles readiness/install failures, not post-deploy DAST rollback.

## 6. Monitoring optional
Run `bash scripts/install-monitoring.sh` only on selected sandbox cluster. It installs a versioned kube-prometheus-stack and dashboard configmap. Re-deploy with monitoring_enabled=true after CRDs installed. Port-forward Grafana locally; obtain generated admin credential via Kubernetes secret only as authorized operator; never paste it in the repository. Dashboard queries use HTTP request rate, errors, p95 and decisions. Azure Log Analytics via OMS agent gives platform logs. Set actual alert destinations and budgets manually.

## 7. GitOps alternative
Set up Argo CD in authorized sandbox, using an appropriate restricted AppProject. Download signed release manifest and verify Cosign **before** generating values:
```bash
python3 scripts/release_values.py release.json > helm/tradeops/environments/dev.release.yaml
```
Review and commit through PR; Argo CD Application references that file. Sync manually. Never run Helm CD and Argo CD against the same release concurrently; use a separate namespace/cluster or relinquish Helm management. GitOps automatic image update is intentionally not enabled.

## 8. Cleanup
See [controlled cleanup](../scripts/cleanup.md). Never delete an entire unrelated subscription. Confirm costs and review destroy plans explicitly.
