# Validation evidence

TradeOps 360 is an original synthetic portfolio reference, not client code or a deployed trading system. The following evidence is from actual GitHub Actions job logs and local commands. A successful scan invocation does not imply zero findings.

## Verified execution

| Check | Observed result | Evidence |
|---|---|---|
| Repository validation, Bash syntax, Python guards | PASS, 5/5 Python tests | Local commands below |
| Java 21 Maven compile and unit tests | PASS, 7 tests, 0 failures/errors | [Application CI job](https://github.com/akhileshsoniits/tradeops-azure-devsecops-platform/actions/runs/53045806605/job/164256013040) |
| Gitleaks | PASS on follow-up commit; earlier local Sonar script false positives corrected | [Application CI job](https://github.com/akhileshsoniits/tradeops-azure-devsecops-platform/actions/runs/53045806605/job/164256013040) |
| CodeQL SAST | PASS; first run scanned all 16 Java files and uploaded results | [CodeQL run](https://github.com/akhileshsoniits/tradeops-azure-devsecops-platform/actions/runs/53043960173/job/164249927081) |
| Terraform provider schema validation | PASS for bootstrap and all four environment roots after hardening | [Infrastructure and Helm CI](https://github.com/akhileshsoniits/tradeops-azure-devsecops-platform/actions/runs/53045806661/job/164256013324) |
| Helm | PASS, lint and rendered manifest assertions | Same infrastructure run |
| Checkov / Trivy IaC | Both executed. 57 Checkov passed, 24 failed; Trivy 1 high, 0 critical after remediation. Review findings, not a compliance pass. | Same infrastructure run |
| Docker image build | PASS for all three services in the disposable cluster run | [Kubernetes lab job](https://github.com/akhileshsoniits/tradeops-azure-devsecops-platform/actions/runs/53045487069/job/164254970339) |
| Kubernetes Helm deployment | PASS; 5/5 expected pods across all 3 deployments, using registry digest references | Same Kubernetes lab job |
| Synthetic API integration | PASS: readiness, accepted/rejected trade, validation, idempotency, conflict, sign-off and report summary | Same Kubernetes lab job |
| Monitoring | PASS: live Prometheus targets for all three services, Grafana deployment and dashboard ConfigMap | Same Kubernetes lab job |
| Local Sonar, Trivy dependency/image and ZAP | Workflows run independently; inspect current Actions conclusions and artifacts. Earlier dependency scanner failures were Maven 429 and file-analyzer coverage; earlier Sonar failures were bootstrap and plugin resolution. No pass claimed from failed runs. | [Live runs](https://github.com/akhileshsoniits/tradeops-azure-devsecops-platform/actions) |

## IaC finding review

The original Trivy configuration scan reported critical unrestricted network access (storage and AKS API). Remediation introduced a storage deny-default firewall with mandatory egress IPs, nonempty narrow AKS CIDRs, and disabled Key Vault public access. The follow-up Trivy config scan recorded **zero critical and one high**: bypass for trusted Microsoft services is not allowed. This is intentionally restrictive; enabling a bypass merely to satisfy a scanner would expand access. Checkov still reports 24 failed policy checks; the lab does not assert compliance. These cover storage replication, public endpoint, telemetry, private endpoints and CMK; ACR Basic SKU, geo-replication, registry-native scanning/trust, retention and private networking; and AKS private API, SLA, disk encryption, ephemeral disks, pod density and system-pool isolation. Its static AKS IP finding also requires review against the actual input-based plan. Registry-native trust/Defender are not substitutes for the existing Trivy/Cosign CI controls. Enterprise requirements need an approved hardened design and runtime validation. No findings are suppressed.

## Local reproducible checks

- `python3 scripts/validate_repo.py` — PASS.
- `python3 -m unittest discover -s tests -p test_tools.py -v` — 5/5 PASS.
- `bash -n` for shell scripts — PASS.

## Scope still requiring a real authorized subscription

Actual Azure resource creation, remote Terraform plan/apply, Azure OIDC, live ACR push and keyless Cosign signing, AKS promotion and Azure Monitor must be run in an approved sandbox. Do not mistake a kind cluster for Azure AKS. External Sonar release gate requires a configured approved server and token, separate from disposable CI. GitHub Environments and protection settings must be configured before manual cloud release.

[Deployment instructions](deployment.md) · [Workflow history](https://github.com/akhileshsoniits/tradeops-azure-devsecops-platform/actions)
