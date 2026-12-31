# DevSecOps controls and threat model

| Stage | Tool | Gate |
|---|---|---|
| PR / CI | Gitleaks | Secret scan blocks CI |
| CI | Maven + JaCoCo | Tests and reports; set coverage policy via Sonar |
| CI | CodeQL | Java static analysis, results in GitHub code scanning |
| CI / release | Trivy | HIGH/CRITICAL dependency and image findings fail jobs |
| Infra CI | Checkov + Trivy config | Full findings review (informational, intentionally not zero-finding; lab network/cost exceptions) |
| CI / non-prod CD | OWASP ZAP passive API DAST | Medium/high findings or tool errors fail test; only authorized local/port-forwarded lab |
| Release | SonarQube | Server quality gate required; no token = no publish |
| Release | Trivy CycloneDX | Generate per-image SBOM |
| Release | Cosign (keyless) | Sign pushed immutable digest with GitHub OIDC |
| Deploy | Cosign verify | Require exact release workflow + GitHub issuer |

CI is triggered by pull_request (not pull_request_target); minimal token permissions, no Azure secrets in untrusted PR builds. Release and cloud deploy jobs are main-only and manually dispatched, with environment protections configured by the operator. Use action SHAs, dependency review and immutable base image digests for tighter supply-chain posture. Versions are controlled and major/patch tags used in workflows for readability; automated Dependabot opens reviewable updates.
## Security assumptions / residual risks
- No auth on synthetic service. Internal ClusterIP, namespace isolation, non-root containers, read-only roots and restricted security context. Do not publicly expose the API, especially reporting or EOD endpoints.
- Registry Basic has an authenticated public endpoint. State has HTTPS-only private blob containers, shared keys disabled and a deny-by-default firewall with explicit trusted egress IPs. AKS requires non-empty narrow authorized IP ranges. Key Vault uses RBAC, purge protection and disabled public access; no secrets are read or stored by this application. Production private networking needs runners/private endpoints, egress policies and separate subscriptions.
- Terraform plan/apply workflow cannot compare sensitive resource attributes from public logs. Review securely; same action fingerprint is a drift guard only. Protected environments are a prerequisite and require reviewer configuration.
- Reporting state is memory-only; no durable/event bus guarantees. Idempotency is bounded and lost on restart. A real trading platform needs durable transactional audit, authenticated business sign-off, data governance, risk controls, resilient queues and DR.
- IaC findings are informational in the lab for deliberate exceptions; do not call the repository compliant. Review and resolve findings before any real deployment. SAST/DAST results, coverage, scan false positives and runtime posture are not claimed until workflows actually run.
