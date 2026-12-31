"""Repository structural and rendered manifest checks; no cloud calls."""
from pathlib import Path
import json, sys, xml.etree.ElementTree as ET
import yaml
root=Path(__file__).resolve().parents[1]
for p in root.rglob("pom.xml"): ET.parse(p)
for p in root.rglob("*.json"):
    if not any(part in {".terraform","target","artifacts"} for part in p.parts): json.loads(p.read_text())
for p in root.rglob("*.yml"):
    if not any(part in {".terraform","target","artifacts"} for part in p.parts):
        yaml.safe_load(p.read_text())
for p in root.rglob("*.yaml"):
    if "templates" not in p.parts and not any(part in {".terraform","target","artifacts"} for part in p.parts):
        list(yaml.safe_load_all(p.read_text()))
for e in ("dev","qa","uat","prod"):
    assert (root/"infrastructure/environments"/e/"main.tf").exists()
assert "admin_enabled                 = false" in (root/"infrastructure/modules/acr/main.tf").read_text()
assert "local_account_disabled            = true" in (root/"infrastructure/modules/aks/main.tf").read_text()
assert "shared_access_key_enabled       = false" in (root/"infrastructure/bootstrap/main.tf").read_text()
assert "-auto-approve" not in (root/".github/workflows/infrastructure-cd.yml").read_text()
assert "type: ClusterIP" in (root/"helm/tradeops/templates/workloads.yaml").read_text()
if len(sys.argv)>1:
    docs=[d for d in yaml.safe_load_all(Path(sys.argv[1]).read_text()) if d]
    deployments=[d for d in docs if d["kind"]=="Deployment"]
    assert len(deployments)==3
    for d in deployments:
        spec=d["spec"]["template"]["spec"]
        assert spec["securityContext"]["runAsNonRoot"] and spec["automountServiceAccountToken"] is False
        for c in spec["containers"]:
            assert "@sha256:" in c["image"] and c["securityContext"]["allowPrivilegeEscalation"] is False
            assert c["securityContext"]["readOnlyRootFilesystem"] and "readinessProbe" in c and "livenessProbe" in c
    assert all(d["spec"]["type"]=="ClusterIP" for d in docs if d["kind"]=="Service")
    assert len([d for d in docs if d["kind"]=="HorizontalPodAutoscaler"])==2
print("PASS: XML/YAML/JSON structure, environment roots and safety assertions" + ("; rendered Helm manifests" if len(sys.argv)>1 else ""))
