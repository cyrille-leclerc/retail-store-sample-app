#!/usr/bin/env bash
# Collects what the DDOT migration runs in Docker Compose, for review: the merged Compose configuration, and, for each
# container of the project, its image, command, effective environment variables, and the startup lines of its SDK.
# Secret values are redacted: every variable whose name contains KEY, PASSWORD, PASS, SECRET, or TOKEN.
#
# Usage: out/compose/collect.sh [output directory, default: out/compose/snapshot]
# Run it from src/app, where docker-compose.yaml and docker-compose.ddot.yml are. Don't pass the env file that holds
# the Datadog API key: the merged configuration is rendered without it.
set -euo pipefail

PROJECT=retail-sample
OUT=${1:-$(dirname "$0")/snapshot}
rm -rf "$OUT"
mkdir -p "$OUT/containers"
SECRET_NAMES='KEY|PASSWORD|PASS|SECRET|TOKEN'

redact() { sed -E "s/^([A-Z0-9_]*(${SECRET_NAMES})[A-Z0-9_]*)=.*/\1=<redacted>/"; }

# Merged Compose configuration, without the env file: secrets render empty
DD_ENV=${DD_ENV:-ddot-compose-dryrun} DD_HOSTNAME=${DD_HOSTNAME:-retail-store-compose-dryrun} DB_PASSWORD='<redacted>' \
  docker compose -f docker-compose.yaml -f docker-compose.ddot.yml config 2>/dev/null \
  | sed -E "s/^( +[A-Z0-9_]*(${SECRET_NAMES})[A-Z0-9_]*): .+/\1: <redacted>/" > "$OUT/compose-config.yaml"

{
  echo "# Docker Compose project $PROJECT, collected $(date -u +%Y-%m-%dT%H:%M:%SZ)"
  echo
  docker compose -p "$PROJECT" ps --format 'table {{.Service}}\t{{.Image}}\t{{.Status}}'
} > "$OUT/overview.txt"

for c in $(docker compose -p "$PROJECT" ps --format '{{.Name}}'); do
  svc=$(docker inspect -f '{{index .Config.Labels "com.docker.compose.service"}}' "$c")
  f="$OUT/containers/$svc.txt"
  {
    echo "# $svc ($c)"
    echo
    echo "## Image";       docker inspect -f '{{.Config.Image}}' "$c"
    echo
    echo "## Entrypoint and command"; docker inspect -f '{{json .Config.Entrypoint}} {{json .Config.Cmd}}' "$c"
    echo
    echo "## Labels (com.datadoghq.*)"
    docker inspect -f '{{range $k, $v := .Config.Labels}}{{$k}}={{$v}}{{"\n"}}{{end}}' "$c" | grep '^com\.datadoghq\.' || true
    echo
    echo "## Effective environment (image and Compose), secrets redacted"
    docker inspect -f '{{range .Config.Env}}{{.}}{{"\n"}}{{end}}' "$c" | grep -v '^$' | sort | redact
    echo
    echo "## SDK startup lines"
    docker logs "$c" 2>&1 | grep -E 'Picked up JAVA_TOOL_OPTIONS|DATADOG TRACER CONFIGURATION' | head -2 \
      | sed -E 's/"(api_key|apiKey|application_key)":"[^"]*"/"\1":"<redacted>"/g' || true
  } > "$f"
done

# DDOT Collector: the components that the converter added, from the startup logs
docker logs "${PROJECT}-ddot-collector-1" 2>&1 \
  | grep -oE 'otelcol.component.id:[^,]+,otelcol.component.kind:[a-z]+' | sort -u > "$OUT/ddot-collector-components.txt" || true

# Safety: no unredacted secret variable. A Datadog API key is 32 hexadecimal characters: list any such value for review.
if grep -rEn "^[A-Z0-9_]*(${SECRET_NAMES})[A-Z0-9_]*=[^<]" "$OUT/containers"; then
  echo "error: unredacted secret in $OUT" >&2; rm -rf "$OUT"; exit 1
fi
if grep -rEnw '[0-9a-f]{32}' "$OUT"; then
  echo "error: a 32-hexadecimal-character value, possibly an API key, is in $OUT: review it" >&2; rm -rf "$OUT"; exit 1
fi
echo "Collected into $OUT"
