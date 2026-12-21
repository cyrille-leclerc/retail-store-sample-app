#!/usr/bin/env bash
# Collects what the DDOT migration deployed on the current kubectl context, for review:
# workloads, pods, Helm values, OpenTelemetry Collector configurations, the Instrumentation,
# and the DatadogAgent. Secrets are never collected; noisy metadata is removed.
#
# Usage: out/collect.sh [output directory, default: out/<kubectl context>]
set -euo pipefail

CONTEXT=$(kubectl config current-context)
OUT=${1:-$(dirname "$0")/$CONTEXT}
NAMESPACES=(default opentelemetry-operator-system datadog cert-manager)
rm -rf "$OUT"
mkdir -p "$OUT"

# kubectl JSON on stdin -> YAML without managedFields, resourceVersion, uid, status of the pods' conditions,
# and the kubectl.kubernetes.io/last-applied-configuration annotation, which repeats the whole object
clean() {
  python3 -I -c '
import json, sys, yaml
NOISY_META = ("managedFields", "resourceVersion", "uid", "generation", "selfLink")
def clean(o):
    m = o.get("metadata", {})
    for k in NOISY_META:
        m.pop(k, None)
    a = m.get("annotations") or {}
    a.pop("kubectl.kubernetes.io/last-applied-configuration", None)
    return o
d = json.load(sys.stdin)
items = d["items"] if d.get("kind", "").endswith("List") else [d]
yaml.safe_dump_all([clean(i) for i in items], sys.stdout, sort_keys=False, default_flow_style=False, width=200)
'
}

echo "Collecting from $CONTEXT into $OUT"

# Overview
{
  echo "# kubectl context: $CONTEXT, collected $(date -u +%Y-%m-%dT%H:%M:%SZ)"
  echo
  echo "## Helm releases"; helm list --all-namespaces
  echo
  for ns in "${NAMESPACES[@]}"; do
    echo "## Namespace $ns"
    kubectl get deployments,statefulsets,daemonsets,services -n "$ns" -o wide 2>/dev/null || true
    echo
    kubectl get pods -n "$ns" -o wide 2>/dev/null || true
    echo
  done
} > "$OUT/00-overview.txt"

# Images, injected SDKs, and restarts of every pod
kubectl get pods --all-namespaces -o json | python3 -I -c '
import json, sys
print("namespace\tpod\tinit containers (injected SDK)\tcontainers\trestarts")
for p in json.load(sys.stdin)["items"]:
    s = p["spec"]; st = p.get("status", {})
    init = ",".join(c["image"] for c in s.get("initContainers", [])) or "-"
    ctr = ",".join(c["image"] for c in s["containers"])
    rs = sum(c.get("restartCount", 0) for c in st.get("containerStatuses", []))
    m = p["metadata"]
    print("\t".join([m["namespace"], m["name"], init, ctr, str(rs)]))
' | column -t -s $'\t' > "$OUT/01-images.txt"

for ns in "${NAMESPACES[@]}"; do
  d="$OUT/$ns"; mkdir -p "$d"
  for kind in deployments statefulsets daemonsets services configmaps; do
    [ -n "$(kubectl get "$kind" -n "$ns" -o name 2>/dev/null)" ] || continue
    if [ "$kind" = configmaps ]; then
      # The ConfigMaps of the applications and the collectors, not the cluster CA bundle
      kubectl get configmaps -n "$ns" -o json | python3 -I -c '
import json, sys
d = json.load(sys.stdin)
d["items"] = [i for i in d["items"] if i["metadata"]["name"] != "kube-root-ca.crt"]
json.dump(d, sys.stdout)' | clean > "$d/$kind.yaml"
    else
      kubectl get "$kind" -n "$ns" -o json | clean > "$d/$kind.yaml"
    fi
  done
  kubectl get pods -n "$ns" -o json | clean > "$d/pods.yaml"
  kubectl describe pods -n "$ns" > "$d/pods-describe.txt" 2>/dev/null || true
  kubectl describe deployments,statefulsets,daemonsets -n "$ns" > "$d/workloads-describe.txt" 2>/dev/null || true
done

# Helm: the values of each release, as set and with the chart defaults
mkdir -p "$OUT/helm"
helm list --all-namespaces -o json | python3 -I -c 'import json,sys; [print(r["name"], r["namespace"]) for r in json.load(sys.stdin)]' |
  while read -r release ns; do
    helm get values "$release" -n "$ns" -o yaml > "$OUT/helm/$release.values.yaml"
    helm get values "$release" -n "$ns" --all -o yaml > "$OUT/helm/$release.values-all.yaml"
  done

# OpenTelemetry Operator resources, and the effective configuration of each collector
mkdir -p "$OUT/opentelemetry"
kubectl get opentelemetrycollectors --all-namespaces -o json | clean > "$OUT/opentelemetry/opentelemetrycollectors.yaml"
kubectl get instrumentations --all-namespaces -o json | clean > "$OUT/opentelemetry/instrumentations.yaml"
kubectl get opentelemetrycollectors --all-namespaces -o json | python3 -I -c '
import json, sys, yaml, os
out = sys.argv[1]
for c in json.load(sys.stdin)["items"]:
    with open(os.path.join(out, c["metadata"]["name"] + ".config.yaml"), "w") as f:
        yaml.safe_dump(c["spec"]["config"], f, sort_keys=False, default_flow_style=False, width=200)
' "$OUT/opentelemetry"

# Datadog Operator resources
mkdir -p "$OUT/datadog"
kubectl get datadogagents --all-namespaces -o json | clean > "$OUT/datadog/datadogagents.yaml"

# Safety: no Secret was collected, and the Datadog API key appears in no file
if grep -rlE '^kind: Secret$' "$OUT" >/dev/null; then echo "error: a Secret was collected" >&2; exit 1; fi
if [ -f "$HOME/.config/ddot-install.env" ]; then
  key=$(sed -n 's/^export DD_API_KEY=//p' "$HOME/.config/ddot-install.env")
  if [ -n "$key" ] && grep -rqF -- "$key" "$OUT"; then echo "error: the Datadog API key appears in $OUT" >&2; rm -rf "$OUT"; exit 1; fi
fi
echo "Done: $(find "$OUT" -type f | wc -l | tr -d ' ') files"
