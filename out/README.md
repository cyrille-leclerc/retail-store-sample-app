# What the DDOT migration deployed

A snapshot of the `rancher-desktop` cluster after dry run 5, for review. `collect.sh` collected it from the current kubectl context. Run it again to refresh it: `out/collect.sh [output directory]`.

It never collects Secrets. It removes noisy metadata: `managedFields`, `resourceVersion`, `uid`, and the `last-applied-configuration` annotation. It checks that the Datadog API key appears in no file.

| Path                                             | What it shows                                                                                                                                                                                                           |
| ------------------------------------------------ | ----------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------- |
| `rancher-desktop/00-overview.txt`                | Helm releases, and the workloads, services, and pods of each namespace                                                                                                                                                  |
| `rancher-desktop/01-images.txt`                  | Each pod's images, its injected SDK init container, and its restarts                                                                                                                                                    |
| `rancher-desktop/default/`                       | The application: `deployments.yaml`, `statefulsets.yaml` (the middleware), `pods.yaml` with the environment that the OpenTelemetry Operator injected, `configmaps.yaml`, `services.yaml`, and `kubectl describe` output |
| `rancher-desktop/opentelemetry-operator-system/` | The OpenTelemetry Operator, the `cluster` and `daemon` DDOT Collectors, and kube-state-metrics                                                                                                                          |
| `rancher-desktop/datadog/`                       | The Datadog Operator, the Datadog Agent and Cluster Agent, and the `DatadogAgent` resource                                                                                                                              |
| `rancher-desktop/cert-manager/`                  | cert-manager                                                                                                                                                                                                            |
| `rancher-desktop/helm/`                          | Each Helm release's values: `*.values.yaml` as set, and `*.values-all.yaml` with the chart defaults                                                                                                                     |
| `rancher-desktop/opentelemetry/`                 | The `Instrumentation` and `OpenTelemetryCollector` resources, and the effective configuration of each Collector (`*.config.yaml`)                                                                                       |

Where to look first:

- **Injection:**
  - `default/pods.yaml`: the `instrumentation.opentelemetry.io/inject-*` annotations, the `opentelemetry-auto-instrumentation-*` init containers, and the `OTEL_*` and `DD_*` environment variables;
  - `01-images.txt`: the injected SDK of each pod.
- **Pipelines:** `opentelemetry/opentelemetry-kube-stack-daemon.config.yaml`. Look at the receivers, the `k8s_attributes` and `resource/global` processors, the `datadog/connector` before the sampling pipeline, and the `datadog/exporter`.
- **The SDKs' configuration:** `opentelemetry/instrumentations.yaml`, with the DDOT SDK images and the shared `env`.
- **The Datadog Agent's role:** `datadog/datadogagents.yaml`. It's only an enabler of the DDOT SDK features: Kubernetes events are on, log collection and kube-state-metrics are off.

The `loadgen-scripts` ConfigMaps in `default` are scratch resources of the dry run's load test.
