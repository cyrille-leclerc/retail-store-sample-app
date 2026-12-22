#!/usr/bin/env bash
# Runs the load generator of src/load-generator in the Compose network, against ui:8080, for $1 seconds (default 1800).
set -euo pipefail
docker rm -f retail-upstream-load >/dev/null 2>&1 || true
docker volume create retail-upstream-load-scripts >/dev/null
docker run --rm -v retail-upstream-load-scripts:/scripts --entrypoint bash \
  public.ecr.aws/aws-containers/retail-store-sample-utils:load-gen.1.2.1 -c "cp /artillery/* /scripts"
docker run -d --name retail-upstream-load --network retail-upstream_default -v retail-upstream-load-scripts:/scripts \
  artilleryio/artillery:2.0.22 run -t http://ui:8080 \
  --overrides "{\"config\":{\"phases\":[{\"duration\":${1:-1800},\"arrivalRate\":1}]}}" /scripts/scenario.yml
