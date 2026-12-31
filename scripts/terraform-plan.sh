#!/usr/bin/env bash
set -euo pipefail
case "${TARGET:?}" in dev|qa|uat|prod) ;; *) exit 1;; esac
: "${STATE_ACCOUNT:?Set GitHub environment variable STATE_ACCOUNT}"
: "${TF_VAR_subscription_id:?}" "${TF_VAR_acr_name:?}" "${TF_VAR_name_suffix:?}"
: "${TF_VAR_aks_admin_group_ids:?}" "${TF_VAR_deploy_principal_id:?}" "${TF_VAR_authorized_ip_ranges:?Set explicit trusted AKS API CIDRs}"
root="infrastructure/environments/$TARGET"
# No sensitive output in public workflow logs, no plan artifacts.
umask 077
if ! terraform -chdir="$root" init -input=false \
  -backend-config="resource_group_name=rg-tradeops-shared" \
  -backend-config="storage_account_name=$STATE_ACCOUNT" \
  -backend-config="container_name=tfstate-$TARGET" \
  -backend-config="key=platform.tfstate" \
  -backend-config="use_azuread_auth=true" \
  -backend-config="use_oidc=true" > "$RUNNER_TEMP/tradeops-plan-init.log" 2>&1; then
  echo "Terraform init failed; check state, OIDC and storage RBAC."; exit 1
fi
terraform -chdir="$root" validate -no-color
if ! terraform -chdir="$root" plan -input=false -lock-timeout=5m -out="$RUNNER_TEMP/tradeops-plan.tfplan" > "$RUNNER_TEMP/tradeops-plan-output.log" 2>&1; then
  echo "Terraform plan failed; inspect locally in the sandbox."; exit 1
fi
terraform -chdir="$root" show -json "$RUNNER_TEMP/tradeops-plan.tfplan" > "$RUNNER_TEMP/tradeops-plan.json"
