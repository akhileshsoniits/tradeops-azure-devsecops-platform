#!/usr/bin/env bash
# Disposable GitHub-hosted runner ONLY. No external Sonar credentials or Azure charges.
set -euo pipefail
[[ "${GITHUB_ACTIONS:-}" == true && "${RUNNER_ENVIRONMENT:-}" == github-hosted ]]
mkdir -p artifacts
docker run -d --name tradeops-sonar -p 127.0.0.1:9000:9000 \
  -e SONAR_ES_BOOTSTRAP_CHECKS_DISABLE=true sonarqube:community
url=http://127.0.0.1:9000
for i in $(seq 1 120); do
  if curl -fsS "$url/api/system/status" 2>/dev/null | jq -e '.status=="UP"' >/dev/null 2>&1; then break; fi
  if [[ "$i" == 120 ]]; then docker logs --tail 60 tradeops-sonar; exit 1; fi
  sleep 5
done
# All credentials are generated or used only for the throwaway loopback instance.
SONAR_TOKEN="$(python3 scripts/sonar-lab-api.py bootstrap)"
echo "::add-mask::$SONAR_TOKEN"
export SONAR_TOKEN
set +e
mvn -B -ntp -f applications/pom.xml install org.sonarsource.scanner.maven:sonar-maven-plugin:5.5.0.6356:sonar \
  -Dsonar.projectKey=tradeops-disposable-lab -Dsonar.host.url="$url" -Dsonar.qualitygate.wait=true -Dsonar.qualitygate.timeout=300
rc=$?
set -e
python3 scripts/sonar-lab-api.py evidence
test "$rc" == 0
jq -e '.projectStatus.status=="OK"' artifacts/sonar-gate.json
