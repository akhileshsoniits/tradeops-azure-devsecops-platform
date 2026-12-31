# Validation evidence

TradeOps 360 is an original synthetic portfolio reference, not client code or a deployed trading system. The following evidence is from actual GitHub Actions job logs and local commands. Functional source validated at commit [`fcdbdc5`](https://github.com/akhileshsoniits/tradeops-azure-devsecops-platform/commit/fcdbdc5093738fce664f7ff17c19e18f95d0f361). A successful scan invocation does not imply zero findings. All four triggered workflows completed successfully on the tested functional commit (Application CI, Infrastructure & Helm CI, CodeQL, and the two-job disposable Kubernetes/SonarQube lab); HIGH/CRITICAL vulnerability gates were not suppressed. The full lab is synthetic and does not establish Azure production readiness.

## Verified execution

| Check | Observed result | Evidence |
|---|---|---|
| Repository validation, Bash syntax, Python guards | PASS, 5/5 Python tests | Local commands below |
| Java 21 Maven compile and unit tests | PASS, 7 tests, 0 failures/errors | [Application CI job](https://github.com/akhileshsoniits/tradeops-azure-devsecops-platform/actions/runs/53046549849/job/164258489753) |
| Gitleaks | PASS on follow-up commit; earlier local Sonar script false positives corrected | [Application CI job](https://github.com/akhileshsoniits/tradeops-azure-devsecops-platform/actions/runs/53046549849/job/164258489753) |
| CodeQL SAST | PASS; scanned all 16 Java files and uploaded results | [CodeQL run](https://github.com/akhileshsoniits/tradeops-azure-devsecops-platform/actions/runs/53046549844/job/164258489394) |
| Terraform provider schema validation | PASS for bootstrap and all four environment roots after hardening | [Infrastructure and Helm CI](https://github.com/akhileshsoniits/tradeops-azure-devsecops-platform/actions/runs/53046549838/job/164258489203) |
| Helm | PASS, lint and rendered manifest assertions | Same infrastructure run |
| Checkov / Trivy IaC | Both executed. 57 Checkov passed, 24 failed; Trivy 1 high, 0 critical after remediation. Review findings, not a compliance pass. | Same infrastructure run |
| Docker image build | PASS for all three services in the disposable cluster run | [Kubernetes lab job](https://github.com/akhileshsoniits/tradeops-azure-devsecops-platform/actions/runs/53046549846/job/164258489705) |
| Kubernetes Helm deployment | PASS; 5/5 expected pods across all 3 deployments, using registry digest references | Same Kubernetes lab job |
| Synthetic API integration | PASS: readiness, accepted/rejected trade, validation, idempotency, conflict, sign-off and report summary | Same Kubernetes lab job |
| Monitoring | PASS: live Prometheus targets for all three services, Grafana deployment and dashboard ConfigMap; temporary cluster was deleted after validation | Same Kubernetes lab job |
| SonarQube (disposable server) | PASS — default server quality gate OK after scanner configuration correction | [Sonar job](https://github.com/akhileshsoniits/tradeops-azure-devsecops-platform/actions/runs/53046549846/job/164258489922) |
| Trivy packaged Java dependency gate | PASS with verified nonempty Java package inventory using rootfs, rather than rate-limited Maven POM resolution | [Application job](https://github.com/akhileshsoniits/tradeops-azure-devsecops-platform/actions/runs/53046549849/job/164258489753) |
| Trivy image scan and SBOM | PASS — all 3 image vulnerability gates and CycloneDX inventories after vendor security-package updates. Earlier run failed on Alpine BusyBox/OpenSSL/SQLite CVEs; no vulnerability exclusions or severity downgrades. | Same application job |
| OWASP ZAP passive DAST | PASS on the patched API: zero fail/warn outcomes, 120 ZAP rule statuses marked PASS in passive/safe-mode scan, no medium/high findings. Earlier CORP header warning remediated and smoke assertion added | Same application job |

## IaC finding review

The original Trivy configuration scan reported critical unrestricted network access (storage and AKS API). Remediation introduced a storage deny-default firewall with mandatory egress IPs, nonempty narrow AKS CIDRs, and disabled Key Vault public access. The follow-up Trivy config scan recorded **zero critical and one high**: bypass for trusted Microsoft services is not allowed. This is intentionally restrictive; enabling a bypass merely to satisfy a scanner would expand access. Checkov still reports 24 failed policy checks; the lab does not assert compliance. These cover storage replication, public endpoint, telemetry, private endpoints and CMK; ACR Basic SKU, geo-replication, registry-native scanning/trust, retention and private networking; and AKS private API, SLA, disk encryption, ephemeral disks, pod density and system-pool isolation. Its static AKS IP finding also requires review against the actual input-based plan. Registry-native trust/Defender are not substitutes for the existing Trivy/Cosign CI controls. Enterprise requirements need an approved hardened design and runtime validation. No findings are suppressed.

## Local reproducible checks

- `python3 scripts/validate_repo.py` — PASS.
- `python3 -m unittest discover -s tests -p test_tools.py -v` — 5/5 PASS.
- `bash -n` for shell scripts — PASS.

## Scope still requiring a real authorized subscription

Actual Azure resource creation, remote Terraform plan/apply, Azure OIDC, live ACR push and keyless Cosign signing, AKS promotion and Azure Monitor must be run in an approved sandbox. Do not mistake a kind cluster for Azure AKS. External Sonar release gate requires a configured approved server and token, separate from disposable CI. GitHub Environments and protection settings must be configured before manual cloud release.

[Deployment instructions](deployment.md) · [Workflow history](https://github.com/akhileshsoniits/tradeops-azure-devsecops-platform/actions)
