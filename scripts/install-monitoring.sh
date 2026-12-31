#!/usr/bin/env bash
set -euo pipefail
: "${MONITORING_CHART_VERSION:=96.13.1}"
echo "Confirm current kube-context is an authorized sandbox before continuing."
kubectl config current-context
read -r -p "Type INSTALL to deploy monitoring (billable node/storage usage): " confirm
[[ "$confirm" == INSTALL ]] || exit 1
helm upgrade --install monitoring oci://ghcr.io/prometheus-community/charts/kube-prometheus-stack \
  --version "$MONITORING_CHART_VERSION" -n monitoring --create-namespace \
  -f monitoring/values.yaml --wait --timeout 15m
kubectl -n monitoring create configmap tradeops-dashboard --from-file=monitoring/grafana/tradeops-dashboard.json \
  --dry-run=client -o yaml | kubectl apply -f -
kubectl -n monitoring label configmap tradeops-dashboard grafana_dashboard=1 --overwrite
echo "Enable ServiceMonitor using monitoring.enabled=true on the next verified Helm deployment."
