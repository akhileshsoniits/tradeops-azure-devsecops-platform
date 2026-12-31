"""Bootstrap and query only the disposable SonarQube instance on localhost."""
import base64
import json
import os
import secrets
import sys
from pathlib import Path
from urllib import error, parse, request

URL = "http://127.0.0.1:9000"
PROJECT = "tradeops-disposable-lab"


def api(path, user, secret, data=None):
    auth = base64.b64encode(f"{user}:{secret}".encode()).decode()
    body = parse.urlencode(data).encode() if data is not None else None
    req = request.Request(URL + path, data=body, headers={"Authorization": f"Basic {auth}"})
    try:
        with request.urlopen(req, timeout=30) as response:
            content = response.read()
            return json.loads(content) if content else {}
    except error.HTTPError as exc:
        # Never print authentication material or request bodies.
        raise SystemExit(f"Sonar API {path.split('?')[0]} returned HTTP {exc.code}") from None


def bootstrap():
    # This factory default is only consumed by a fresh, isolated local container.
    initial = "admin"
    password = "Aa1!" + secrets.token_urlsafe(32)
    api("/api/users/change_password", initial, initial,
        {"login": initial, "previousPassword": initial, "password": password})
    data = api("/api/user_tokens/generate", initial, password,
               {"name": "tradeops-ci", "type": "USER_TOKEN"})
    print(data["token"])


def evidence():
    token = os.environ["SONAR_TOKEN"]
    result = api(f"/api/qualitygates/project_status?projectKey={PROJECT}", token, "")
    Path("artifacts/sonar-gate.json").write_text(json.dumps(result, indent=2))
    metrics = api(f"/api/measures/component?component={PROJECT}&metricKeys=coverage,bugs,vulnerabilities,code_smells,duplicated_lines_density", token, "")
    Path("artifacts/sonar-metrics.json").write_text(json.dumps(metrics, indent=2))
    print("SonarQube gate:", result["projectStatus"]["status"])


if __name__ == "__main__":
    if os.environ.get("GITHUB_ACTIONS") != "true" or os.environ.get("RUNNER_ENVIRONMENT") != "github-hosted":
        raise SystemExit("Only run on the disposable GitHub-hosted runner")
    {"bootstrap": bootstrap, "evidence": evidence}[sys.argv[1]]()
