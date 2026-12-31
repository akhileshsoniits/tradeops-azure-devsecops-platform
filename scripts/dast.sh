#!/usr/bin/env bash
# GitHub Linux runners only: scan only the local loopback sandbox.
set -euo pipefail
mkdir -p artifacts
chmod 0777 artifacts
cp security/openapi.yaml artifacts/openapi.yaml
# Baseline API safe mode: treat medium/high alerts as release blockers;
# ZAP exit 2 means findings to classify, not tool failure.
set +e
docker run --rm --network host -v "$PWD/artifacts:/zap/wrk:rw" ghcr.io/zaproxy/zaproxy:stable \
  zap-api-scan.py -t /zap/wrk/openapi.yaml -f openapi -S -J zap.json -T 5
rc=$?
set -e
[[ "$rc" == 0 || "$rc" == 2 ]] || exit "$rc"
python3 - <<'PY'
import json
from pathlib import Path
doc=json.loads(Path("artifacts/zap.json").read_text())
alerts=[a for s in doc.get("site",[]) for a in s.get("alerts",[])]
block=[a.get("name","unknown") for a in alerts if int(a.get("riskcode","0"))>=2]
print("ZAP medium/high findings:",block)
if block: raise SystemExit("Remediate medium/high ZAP findings")
PY
