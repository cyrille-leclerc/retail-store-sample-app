#!/usr/bin/env bash
# Runs docker compose with the files of the dry run. Usage: compose.sh before|after <docker compose args...>
# before: the tracing overlay of the base branch; after: plus docker-compose.datadog.yml. DD_API_KEY and DB_PASSWORD
# come from the caller's environment.
set -euo pipefail
here=$(cd "$(dirname "$0")" && pwd); app="$here/../../src/app"; stage=$1; shift
files=(-f "$app/docker-compose.yml" -f "$app/compose.override.yaml" -f "$app/docker-compose.tracing.yml")
[[ $stage == after ]] && files+=(-f "$app/docker-compose.datadog.yml")
files+=(-f "$here/local-deviations.yml")
exec docker compose -p retail-upstream "${files[@]}" "$@"
