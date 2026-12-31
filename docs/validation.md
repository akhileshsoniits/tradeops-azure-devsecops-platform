# Validation evidence

This is a source-code reference implementation, not a previously deployed production application.
Local environment has Python and shell but does not include Terraform, Helm, Docker or Maven/JDK compilation tooling. Validation therefore covers parseable YAML/JSON/XML, repository safety assertions, shell syntax, and Python tooling tests. Maven compilation/tests, Docker image build, Terraform provider schema validation, Helm rendering, GitHub Actions scans and Azure deployment require their respective tools and configured sandbox. Workflows are provided to perform those checks; no pass/fail results are fabricated.

## Verified locally
- `python3 scripts/validate_repo.py`: PASS — XML/YAML/JSON structure, four environment roots and safety assertions.
- `python3 -m unittest discover -s tests -p test_tools.py -v`: 5/5 PASS — release manifest digest validation and Terraform plan action guards.
- `bash -n` for all shell scripts: PASS.

Not executed: Maven/JDK compilation, Java unit tests, container builds, ZAP/Trivy/Sonar/CodeQL/Checkov scans, actual Terraform validate/plan/apply, Helm render, AKS smoke tests and cloud resources. Do not treat source files or CI configuration as proof that those stages passed.

## Reference documentation
- [Spring Boot 4.2.1 release](https://spring.io/blog/2026/12/17/spring-boot-4-2-1-available-now/)
- [Azure GitHub OIDC](https://learn.microsoft.com/en-us/azure/developer/github/connect-from-azure-openid-connect)
- [Azure AKS and ACR integration](https://learn.microsoft.com/en-us/azure/aks/cluster-container-registry-integration)
- [AzureRM AKS resource reference](https://registry.terraform.io/providers/hashicorp/azurerm/4.59.0/docs/resources/kubernetes_cluster)
- [OWASP ZAP API scan](https://www.zaproxy.org/docs/docker/api-scan/)
- [Trivy releases](https://github.com/aquasecurity/trivy/releases/)
