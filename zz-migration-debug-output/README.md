# Dry run: upstream OpenTelemetry components on Kubernetes

> [!NOTE]
> This folder holds the debug data of the dry run and isn't part of the change. Nothing in the application reads it.
> The change is in `src/*/chart/`, `src/app/templates/components.yaml.gotmpl`, and `README.md`.

## Setup

- **Method:** [`ADAPT-EXISTING-CONFIG.md`](https://github.com/DataDog/opentelemetry-examples/blob/ecf23a04/guides/kubernetes/configuration/opentelemetry-kube-stack/ddot/ADAPT-EXISTING-CONFIG.md)
  of DataDog/opentelemetry-examples#622, at `ecf23a04`, followed by a coding agent. Upstream components only: the
  upstream OpenTelemetry SDKs, the OpenTelemetry Operator, and the OpenTelemetry Collector Contrib. No Datadog Agent.
- **Cluster:** Rancher Desktop, k3s v1.37.3, one node (`lima-rancher-desktop`), Kubernetes cluster name
  `retail-store-upstream`.
- **Datadog:** site `datadoghq.eu`, `deployment.environment.name=retail-upstream-k8s`.
- **Installation:** `ddot/install` with `DD_INSTALL_FLOW=upstream`, `K8S_CLUSTER_TYPE=other`, and
  `TESTING_BASE_URL` set to the guide revision `ecf23a04`. The result was:
  - the OpenTelemetry Kube Stack Helm chart 0.29.0;
  - OpenTelemetry Operator 0.162.0;
  - `otel/opentelemetry-collector-contrib:0.166.0` as the `daemon` and `cluster` OpenTelemetry Collectors;
  - cert-manager v1.21.3;
  - kube-state-metrics v2.17.0.

  The `Instrumentation` `opentelemetry-operator-system/opentelemetry-kube-stack` exports to the `daemon` OpenTelemetry
  Collector on port 4318, with the propagators `tracecontext,baggage`.
- **Application:** retail store 1.6.3 (`d7a380b`), with the images
  `public.ecr.aws/aws-containers/retail-store-sample-<component>:1.6.3`. It runs the following upstream OpenTelemetry
  SDKs, built into the images:
  - the OpenTelemetry Spring Boot starter 2.17.0 for `ui`, `carts`, and `orders`;
  - the `NodeSDK` for `checkout`;
  - the Go SDK, traces only, for `catalog`.
- **Deployment:** `scripts/deploy.sh` reproduces `src/app/helmfile.yaml` with `helm upgrade --install`, because
  `helmfile` isn't installed on the machine. With `OTEL_INSTRUMENTATION=<namespace>/<name>`, it turns on
  `opentelemetry.enabled`.
- **Traffic:** `scripts/load-generator.yaml`, the Artillery scenario of `src/load-generator`, 1 user per second against
  `http://ui.default.svc`.

## Folder map

| Path | Content |
|---|---|
| `before/cluster/` | Pods, workloads (Secrets redacted), Helm releases, Secret names, and the runtime environment before the migration |
| `before/repo-rendered/manifests.yaml` | The manifests of the base branch, rendered by `scripts/deploy.sh template` |
| `after/cluster/` | The same captures after the migration, the `Instrumentation`, and the `OpenTelemetryCollector` resources (API key reference only) |
| `after/repo-rendered/manifests.yaml` | The manifests of the branch, rendered with `OTEL_INSTRUMENTATION=opentelemetry-operator-system/opentelemetry-kube-stack` |
| `diff/` | The source diff, and the diffs of the rendered manifests, the runtime environment, and the pods |
| `verify/verify-results.md` | The checks after the rollout, and their results |
| `verify/spring-starter-global-sdk-experiment.md` | Why the Java services need `OTEL_EXPORTER_OTLP_PROTOCOL=http/protobuf` |
| `skill-findings.md` | The findings about the guide and its installer |
| `env.sh`, `rollout-times.env` | The variables of the dry run, and the rollout time of each step |
| `scripts/` | The deployment script and the load generator |

## Local deviations

These deviations apply to the cluster of the dry run only, not to the change:

- `scripts/deploy.sh` replaces `helmfile`. Its `--set` flags are the values of `src/app/helmfile.yaml`.
- The installer ran with `TESTING_BASE_URL` at the guide revision `ecf23a04`, because the published installer `v0.1.1`
  writes the chart's default propagators, which crash the Spring Boot starter (finding F-01).
- The load generator runs as a Pod in the `load-generator` namespace with `--overrides`, because the Pod example of
  `src/load-generator` fails (finding F-09).

## Rollback

Revert the commit of the change, or deploy without `OPENTELEMETRY_INSTRUMENTATION`: the charts then leave the
OpenTelemetry SDKs off. The `resource.opentelemetry.io/*` pod annotations stay, and are harmless without an
OpenTelemetry Collector.
