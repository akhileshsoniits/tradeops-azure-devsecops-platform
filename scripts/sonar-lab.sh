#!/usr/bin/env bash
# Disposable GitHub-hosted runner ONLY. No external Sonar credentials or Azure charges.
set -euo pipefail
[[ "${GITHUB_ACTIONS:-}" == true && "${RUNNER_ENVIRONMENT:-}" == github-hosted ]]
mkdir -p artifacts
docker run -d --name tradeops-sonar -p 127.0.0.1:9000:9000 \
  -e SONAR_ES_BOOTSTRAP_CHECKS_DISABLE=true sonarqube:community
url=http://127.0.0.1:9000
for i in $(seq 1 120); do
  if curl -fsS "$url/api/system/status" | jq -e '.status=="UP"' >/dev/null 2>&1; then break; fi
  if [[ "$i" == 120 ]]; then docker logs --tail 60 tradeops-sonar; exit 1; fi
  sleep 5
done
# Rotate the initial disposable server password and use a short-lived token.
password="$(openssl rand -hex 24)"
echo "::add-mask::$password"
curl -fsS -u admin:admin -X POST "$url/api/users/change_password" \
  --data-urlencode login=admin --data-urlencode previousPassword=admin --data-urlencode "password=$password" >/dev/null
token="$(curl -fsS -u "admin:$password" -X POST "$url/api/user_tokens/generate" --data-urlencode name=tradeops-ci | jq -er .token)"
echo "::add-mask::$token"
export SONAR_TOKEN="$token"
key=tradeops-disposable-lab
# Preserve the server's default quality gate. Capture scan and actual gate status even on failure.
set +e
mvn -B -ntp -f applications/pom.xml verify sonar:sonar \
  -Dsonar.projectKey="$key" -Dsonar.host.url="$url" -Dsonar.qualitygate.wait=true -Dsonar.qualitygate.timeout=300
rc=$?
set -e
curl -fsS -u "$token:" "$url/api/qualitygates/project_status?projectKey=$key" > artifacts/sonar-gate.json
curl -fsS -u "$token:" "$url/api/measures/component?component=$key&metricKeys=coverage,bugs,vulnerabilities,code_smells,duplicated_lines_density" > artifacts/sonar-metrics.json
jq '.projectStatus.status' artifacts/sonar-gate.json
test "$rc" == 0
jq -e '.projectStatus.status=="OK"' artifacts/sonar-gate.json
