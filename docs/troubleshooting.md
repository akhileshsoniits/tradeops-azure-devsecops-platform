# Operational playbook and senior-level interview notes

| Symptom | First checks | Remediation |
|---|---|---|
| Terraform 403 on backend | OIDC subject / state container role, tenant & subscription | Confirm environment-specific identity and RBAC propagation; never enable storage keys as shortcut |
| Terraform lock busy | Existing plan/apply jobs, concurrency group | Wait for active operation. Only force-unlock after explicit owner investigation |
| Plan changed / destructive action | New state/concurrent edits; failed fingerprint or delete guard | Review latest plan in a secure location, restart approvals; controlled manual destroy only |
| AKS unauthorized | User-role assignment, kubelogin, correct context | Use Entra user credentials; namespace writer role, no admin kubeconfig |
| ImagePullBackOff | Verify digest and ACR login server, kubelet managed identity | Correct AcrPull assignment, check network and digest existence |
| Cosign verification fails | Release workflow identity, digest, issuer, registry access | Rebuild through approved release pipeline; do not bypass signature gate |
| CrashLoopBackOff | `kubectl -n tradeops describe pod ...`, logs --previous, startup probe | Review env, memory/cpu and port; fix and rerun verified release |
| Trade API 503 | Risk/reporting Service endpoints, probes, network policy | Check dependency rollout and logs; bounded retries with same UUID |
| Sonar gate fails | Project configuration, test coverage, server reachability | Resolve findings, re-run. Do not disable gate to ship |
| ZAP alerts / 5xx | Inspect report, endpoint reachability and API headers | Remediate and retry only on authorized dev/QA/UAT |
| Grafana no data | ServiceMonitor CRDs, labels/namespace selector, Prometheus targets | Enable monitoring values after stack installation; check /actuator/prometheus |
| Costs rising | Azure Cost Management by Project tag; node scale / LAW usage | Reduce idle lab nodes/retention; clean up approved environments |

## Explain in an interview
- Why modular IaC? Reusable child modules, per-environment inputs and independent state; review plan before apply.
- Why OIDC? Short-lived federated credentials replace long-lived service principal secrets. Separate roles by plan, apply, build and deployment.
- Why both SAST and DAST? Static code review occurs before deployment, passive API scanning after the synthetic service is running; SCA/Trivy identify vulnerable dependencies/images.
- Why sign an image digest? Tags can change; exact digest and trusted workflow signature define the immutable artifact.
- Why not autoscale every service? Reporting is in-memory singleton in this lab. Real reporting needs a durable store before replication.
- Why separate infrastructure and application pipelines? Independent release lifecycles, blast radii, permissions and environment approvals.
