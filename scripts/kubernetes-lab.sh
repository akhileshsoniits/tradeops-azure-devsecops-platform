#!/usr/bin/env bash
# Disposable GitHub-hosted Linux runner. No Azure authentication or resource usage.
set -euo pipefail
[[ "${GITHUB_ACTIONS:-}" == true && "${RUNNER_ENVIRONMENT:-}" == github-hosted ]]
mkdir -p artifacts
registry=localhost:5001
docker run -d --name tradeops-registry -p 127.0.0.1:5001:5000 registry:2
kind create cluster --name tradeops-ci --wait 5m
docker network connect kind tradeops-registry
for node in $(kind get nodes --name tradeops-ci); do
  docker exec "$node" mkdir -p /etc/containerd/certs.d/localhost:5001
  printf '[host."http://tradeops-registry:5000"]\n  capabilities = ["pull", "resolve"]\n' | \
    docker exec -i "$node" tee /etc/containerd/certs.d/localhost:5001/hosts.toml >/dev/null
done
# Smoke the same immutable digest deployment path used in AKS.
jq -n --arg registry "$registry" '{registry:$registry, services:{}, monitoring:{enabled:true}}' > /tmp/tradeops-values.json
for svc in trade-service risk-service reporting-service; do
  image="$registry/$svc:ci"
  docker build --build-arg SERVICE="$svc" -t "$image" .
  docker push "$image"
  digest="$(docker image inspect "$image" --format '{{index .RepoDigests 0}}' | cut -d@ -f2)"
  [[ "$digest" =~ ^sha256:[a-f0-9]{64}$ ]]
  jq --arg svc "$svc" --arg digest "$digest" '.services[$svc].digest=$digest' /tmp/tradeops-values.json > /tmp/values-next.json
  mv /tmp/values-next.json /tmp/tradeops-values.json
done
kubectl apply -f helm/namespace.yaml
# Use production-shaped ServiceMonitor/Grafana config; trim unused platform components for a temporary CI cluster.
helm upgrade --install monitoring oci://ghcr.io/prometheus-community/charts/kube-prometheus-stack \
  --version 96.13.1 -n monitoring --create-namespace -f monitoring/values.yaml \
  --set alertmanager.enabled=false --set nodeExporter.enabled=false --set kubeStateMetrics.enabled=false \
  --set prometheus.prometheusSpec.retention=1h --wait --timeout 10m
kubectl -n monitoring create configmap tradeops-dashboard --from-file=monitoring/grafana/tradeops-dashboard.json --dry-run=client -o yaml | kubectl apply -f -
kubectl -n monitoring label configmap tradeops-dashboard grafana_dashboard=1 --overwrite
helm upgrade --install tradeops helm/tradeops -n tradeops --wait --atomic --timeout 7m -f /tmp/tradeops-values.json
for svc in trade-service risk-service reporting-service; do
  kubectl -n tradeops rollout status "deployment/$svc" --timeout=5m
done
kubectl -n tradeops get deploy,pods,svc,hpa,servicemonitor,prometheusrule -o wide | tee artifacts/k8s-status.txt
kubectl -n tradeops port-forward svc/trade-service 8080:8080 >/tmp/k8s-trade-forward.log 2>&1 &
forward_pid=$!
trap 'kill "$forward_pid" "${prom_pid:-}" 2>/dev/null || true' EXIT
python3 tests/smoke.py | tee artifacts/k8s-smoke.txt
curl -fsS http://127.0.0.1:8080/actuator/prometheus > artifacts/k8s-app-metrics.txt
kubectl -n monitoring port-forward svc/monitoring-kube-prometheus-prometheus 9090:9090 > /tmp/k8s-prom-forward.log 2>&1 &
prom_pid=$!
# Check actual scrape targets, not merely the existence of a ServiceMonitor object.
for i in $(seq 1 36); do
  if curl -fsS http://127.0.0.1:9090/api/v1/targets > artifacts/k8s-prometheus-targets.json 2>/dev/null && \
      jq -e '[.data.activeTargets[] | select(.labels.namespace=="tradeops" and .health=="up") | .labels.service] | unique | length >= 3' artifacts/k8s-prometheus-targets.json >/dev/null; then break; fi
  [[ "$i" != 36 ]] || exit 1
  sleep 5
done
kubectl -n monitoring rollout status deployment/monitoring-grafana --timeout=3m
kubectl -n monitoring get configmap tradeops-dashboard -o json > artifacts/k8s-dashboard.json
echo "PASS: digest-pinned Kubernetes rollout, API smoke test, Prometheus scrape and Grafana dashboard provisioning"
