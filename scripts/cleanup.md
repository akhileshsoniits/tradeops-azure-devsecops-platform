# Controlled cleanup
Do not run subscription-wide deletion. Stop only this lab.
1. Check `az account show` and the configured environment.
2. Uninstall the tradeops release and monitoring from the authorized cluster if installed.
3. Operator with the proper scoped role: `terraform -chdir=infrastructure/environments/dev plan -destroy -out=destroy.tfplan`, review, then apply the exact saved destroy plan. Repeat individually only for environments actually provisioned.
4. Verify no orphan resources (including node resource groups, disks and public IPs). Purge-protected Key Vault remains recoverable for the configured retention period; do not attempt to bypass it.
5. Destroy bootstrap only after all environment states and resources have been reviewed/removed. Back up state securely first. Removing bootstrap deletes shared registry, identities and state storage. Never destroy shared resources needed by another deployment.
6. Check Azure Cost Management after cleanup. Resource prices, idle allocations and retention obligations can vary.
