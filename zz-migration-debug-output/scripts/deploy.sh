#!/usr/bin/env bash
# Deploys the five releases of src/app/helmfile.yaml with helm, for a cluster without helmfile.
# Usage: deploy.sh <repo root> [template|upgrade] [extra helm args for every release...]
# OTEL_INSTRUMENTATION=<namespace>/<name> turns on opentelemetry.enabled with that Instrumentation.
# ONLY=<release> deploys one release, for a one-workload-at-a-time rollout.
set -euo pipefail
root=$1; mode=${2:-upgrade}; shift 2 || true
cd "$root/src"
otel=()
if [[ -n "${OTEL_INSTRUMENTATION:-}" ]]; then
  otel=(--set opentelemetry.enabled=true --set-string "opentelemetry.instrumentation=$OTEL_INSTRUMENTATION")
fi
run() { # release chart args...
  local r=$1 c=$2; shift 2
  if [[ -n "${ONLY:-}" && "$ONLY" != "$r" ]]; then return 0; fi
  if [[ $mode == template ]]; then
    helm template --skip-tests "$r" "$c" -n default "${otel[@]}" "$@"
  else
    helm upgrade --install "$r" "$c" -n default --wait --timeout 10m "${otel[@]}" "$@"
  fi
}
run catalog catalog/chart --set app.persistence.provider=mysql --set mysql.create=true "$@"
[[ $mode == template && -z "${ONLY:-}" ]] && echo ---
run carts cart/chart --set app.persistence.provider=dynamodb --set dynamodb.create=true "$@"
[[ $mode == template && -z "${ONLY:-}" ]] && echo ---
run orders orders/chart --set app.persistence.provider=postgres --set app.messaging.provider=rabbitmq \
  --set postgresql.create=true --set rabbitmq.create=true "$@"
[[ $mode == template && -z "${ONLY:-}" ]] && echo ---
run checkout checkout/chart --set app.persistence.provider=redis --set app.endpoints.orders=http://orders:80 \
  --set redis.create=true "$@"
[[ $mode == template && -z "${ONLY:-}" ]] && echo ---
run ui ui/chart --set app.endpoints.catalog=http://catalog --set app.endpoints.carts=http://carts \
  --set app.endpoints.checkout=http://checkout --set app.endpoints.orders=http://orders "$@"
