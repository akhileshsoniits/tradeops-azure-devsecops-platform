"""Validate an immutable release manifest and print JSON (valid Helm YAML)."""
import json, re, sys
from pathlib import Path
release=json.loads(Path(sys.argv[1]).read_text())
registry=release["registry"]
if not re.fullmatch(r"[a-z0-9]+\.azurecr\.io",registry):
    raise SystemExit("Invalid ACR registry")
if not re.fullmatch(r"[0-9a-f]{40}",release["source_sha"]):
    raise SystemExit("Invalid source commit SHA")
expected={"trade-service","risk-service","reporting-service"}
images=release["images"]
if set(images)!=expected or any(not re.fullmatch(r"sha256:[0-9a-f]{64}",digest) for digest in images.values()):
    raise SystemExit("Release must contain exactly three SHA256 image digests")
print(json.dumps({"registry":registry,"services":{name:{"digest":digest} for name,digest in images.items()}},indent=2))
