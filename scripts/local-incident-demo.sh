#!/usr/bin/env bash
set -Eeuo pipefail

ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
cd "$ROOT_DIR"

timestamp="$(date -u +%Y%m%dT%H%M%SZ)"
suffix="${timestamp,,}-$$"
image="greengrid-energy-portal:incident-${suffix}"
failed_container="greengrid-incident-failed-${suffix}"
healthy_container="greengrid-incident-recovered-${suffix}"
evidence_dir="$ROOT_DIR/evidence"
evidence_file="$evidence_dir/local-incident-${timestamp}.log"
temp_dir="$(mktemp -d)"

cleanup() {
  docker rm --force "$failed_container" "$healthy_container" >/dev/null 2>&1 || true
  rm -f "$temp_dir/failure-health.json" "$temp_dir/failure-metrics.txt" "$temp_dir/recovery-health.json" "$temp_dir/summary.json"
  rmdir "$temp_dir" 2>/dev/null || true
}
trap cleanup EXIT

mkdir -p "$evidence_dir"
exec > >(tee "$evidence_file") 2>&1

printf 'GreenGrid local Docker incident drill\n'
printf 'Started (UTC): %s\n' "$(date -u +%Y-%m-%dT%H:%M:%SZ)"
printf 'Scope: isolated local containers only; no AWS or shared cloud resources\n'

docker build --quiet --tag "$image" .
printf 'Built image: %s\n' "$image"

docker run --detach --rm --name "$failed_container" --publish 127.0.0.1::3000 --env APP_FAIL=true "$image" >/dev/null
failure_port="$(docker port "$failed_container" 3000/tcp | awk -F: 'NR == 1 { print $NF }')"
failure_url="http://127.0.0.1:${failure_port}"
failure_status=''
for _ in {1..30}; do
  failure_status="$(curl --silent --show-error --output "$temp_dir/failure-health.json" --write-out '%{http_code}' "$failure_url/health" 2>/dev/null || true)"
  [[ "$failure_status" == "503" ]] && break
  sleep 1
done
if [[ "$failure_status" != "503" ]] || ! grep -q '"status":"unhealthy"' "$temp_dir/failure-health.json"; then
  printf 'ERROR: expected simulated failure (HTTP 503); received HTTP %s\n' "${failure_status:-no response}"
  docker logs --tail 20 "$failed_container" || true
  exit 1
fi
printf '\nFailure detected: HTTP %s\n' "$failure_status"
cat "$temp_dir/failure-health.json"
printf '\n'
curl --fail --silent "$failure_url/metrics" >"$temp_dir/failure-metrics.txt"
grep -E '^greengrid_http_(requests|errors)_total ' "$temp_dir/failure-metrics.txt"
docker logs --tail 5 "$failed_container"

docker rm --force "$failed_container" >/dev/null
docker run --detach --rm --name "$healthy_container" --publish 127.0.0.1::3000 "$image" >/dev/null
recovery_port="$(docker port "$healthy_container" 3000/tcp | awk -F: 'NR == 1 { print $NF }')"
recovery_url="http://127.0.0.1:${recovery_port}"
recovery_status=''
for _ in {1..30}; do
  recovery_status="$(curl --silent --show-error --output "$temp_dir/recovery-health.json" --write-out '%{http_code}' "$recovery_url/health" 2>/dev/null || true)"
  [[ "$recovery_status" == "200" ]] && break
  sleep 1
done
if [[ "$recovery_status" != "200" ]] || ! grep -q '"status":"healthy"' "$temp_dir/recovery-health.json"; then
  printf 'ERROR: expected recovered health (HTTP 200); received HTTP %s\n' "${recovery_status:-no response}"
  docker logs --tail 20 "$healthy_container" || true
  exit 1
fi
curl --fail --silent "$recovery_url/api/summary" >"$temp_dir/summary.json"
node -e '
  const fs = require("node:fs");
  const summary = JSON.parse(fs.readFileSync(process.argv[1], "utf8"));
  if (summary.totalFacilities !== 3 || summary.totalGenerationKw !== 690 || summary.facilitiesOffline !== 1) {
    throw new Error("Unexpected recovered summary: " + JSON.stringify(summary));
  }
' "$temp_dir/summary.json"

printf '\nRecovery verified: HTTP %s\n' "$recovery_status"
cat "$temp_dir/recovery-health.json"
printf '\n'
cat "$temp_dir/summary.json"
printf '\n'
docker logs --tail 5 "$healthy_container"
printf '\nCompleted (UTC): %s\n' "$(date -u +%Y-%m-%dT%H:%M:%SZ)"
printf 'Evidence file: %s\n' "$evidence_file"
