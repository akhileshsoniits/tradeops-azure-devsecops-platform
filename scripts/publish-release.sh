#!/usr/bin/env bash
set -euo pipefail
: "${ACR_NAME:?}" "${GITHUB_SHA:?}"
registry="$ACR_NAME.azurecr.io"
[[ "$GITHUB_SHA" =~ ^[0-9a-f]{40}$ ]]
mkdir -p artifacts
az acr login --name "$ACR_NAME"
printf '{}' > artifacts/images.json
# First scan all images; publish none if any gate fails.
for svc in trade-service risk-service reporting-service; do
  image="$registry/$svc:$GITHUB_SHA"
  docker build --build-arg SERVICE="$svc" -t "$image" .
  docker save "$image" -o "/tmp/$svc.tar"
  docker run --rm -v "/tmp/$svc.tar:/image.tar:ro" aquasec/trivy:0.77.0 image \
    --input /image.tar --severity HIGH,CRITICAL --exit-code 1
  docker run --rm -v "/tmp/$svc.tar:/image.tar:ro" aquasec/trivy:0.77.0 image \
    --input /image.tar --format cyclonedx > "artifacts/$svc.cdx.json"
  rm "/tmp/$svc.tar"
done
for svc in trade-service risk-service reporting-service; do
  image="$registry/$svc:$GITHUB_SHA"
  docker push "$image"
  digest="$(az acr repository show --name "$ACR_NAME" --image "$svc:$GITHUB_SHA" --query digest -o tsv)"
  [[ "$digest" =~ ^sha256:[0-9a-f]{64}$ ]]
  cosign sign --yes "$registry/$svc@$digest"
  jq --arg svc "$svc" --arg digest "$digest" '.[$svc]=$digest' artifacts/images.json > artifacts/images.tmp
  mv artifacts/images.tmp artifacts/images.json
done
jq -n --arg registry "$registry" --arg sha "$GITHUB_SHA" --slurpfile images artifacts/images.json \
  '{registry:$registry, source_sha:$sha, images:$images[0]}' > artifacts/release.json
python3 scripts/release_values.py artifacts/release.json >/dev/null
