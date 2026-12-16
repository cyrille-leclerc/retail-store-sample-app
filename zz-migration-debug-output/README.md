# Debug data of the DDOT migration dry run

> [!NOTE]
> Debug data, not part of the change. These are the captures, logs, and reports of a dry run of Datadog's `dd-apm`
> `docker-otel` skills on this repository. Nothing in the application reads this folder.

## Setup

- **Docker host:** Rancher Desktop (`lima-rancher-desktop`, arm64), default runtime `runc` (no Single Step APM
  Instrumentation `dd-shim`).
- **Application:** `retail-store-sample-app` v1.6.3 (`d7a380b`), started with `src/app/docker-compose.yml`,
  `src/app/compose.override.yaml`, and `src/app/docker-compose.tracing.yml`, as the e2e workflow does.
- **Datadog site:** `datadoghq.eu`, environment `retail-dryrun`.
- **Versions:** DDOT Collector `datadog/ddot-collector:7.86.0`; Datadog Agent `gcr.io/datadoghq/agent:7.86.0`;
  DDOT SDK Java agent `dd-java-agent` 1.69.1; DDOT SDK for Node.js `dd-trace` 6.27.0 on Node.js 22; DDOT SDK for Go
  `dd-trace-go` v2.12.0 with Orchestrion v1.15.0.
- **Guide revision:** DataDog/opentelemetry-examples `5d04e676726d37fc26f050439b85c0acaf34ccd7`
  (`ADAPT-EXISTING-CONFIG.md`), with the items of DataDog/opentelemetry-examples#606 that the skill applies ahead of it.
- **Traffic:** the repository's Artillery load generator (`src/load-generator/scripts/run-docker.sh`, 2 virtual users,
  180 s) and the e2e trace assertions (`src/e2e/scripts/assert-traces.sh`) against Jaeger.

## Folder map

| Path | Content |
|---|---|
| `audit.md` | The inventory, the findings by rule, and the decisions approved before the change |
| `skill-findings.md` | The findings about the guide and the skill |
| `reference/` | Datadog's reference `values.yaml` for the DDOT Collector, at the guide revision, and its source |
| `before/` | The Compose configuration rendered with placeholders, the containers, `docker stats`, the load generator and trace assertion results, and the errors before the change |
| `after/` | The same captures after the change |
| `diff/` | The rendered Compose configuration, before against after |
| `env/` | The effective environment of each container (`DD_*`, `OTEL_*`, `JAVA_TOOL_OPTIONS`, `NODE_OPTIONS`), secrets redacted |
| `sdk-startup/` | The startup lines of each SDK |
| `verify/` | The results of `verify-otel` |
| `env.sh`, `rollout-times.env` | The variables used to render the Compose files, and the rollout time of each service |

## Local deviations

- **A second Datadog Agent on the same host.** The Docker engine of Rancher Desktop also runs a local Kubernetes
  cluster with a Datadog Agent DaemonSet, which reports the host `lima-rancher-desktop`. The `dd-agent` service of this
  dry run reports the same hostname, so the host metrics of both Agents overlap. On a real Docker host, there is one
  Datadog Agent.
- **Host tags of the local Kubernetes Agent.** That Agent sets `DD_TAGS=env:production`, which Datadog applies as host
  tags of `lima-rancher-desktop`: the spans and metrics of this dry run show `env:production` next to
  `env:retail-dryrun`.
- **Kubernetes containers on the same Docker engine.** The DDOT Collector configuration leaves out the `k8s_*`
  containers that cri-dockerd runs for the local cluster.
- **Canary without the published OTLP port.** Until the old `otel-collector` is removed, the DDOT Collector runs without
  its `4318:4318` port (`after/canary/canary-no-host-port.yml`, `skill-findings.md` finding 9).
- **The DDOT Collector collects the container logs and metrics**, instead of the Datadog Agent of the guide's Compose
  example, to stay close to the `daemon` OpenTelemetry Collector of Kubernetes (`skill-findings.md`, finding 3).

## Secrets

The values of the variables whose name contains `KEY`, `TOKEN`, `PASSWORD`, or `SECRET` are redacted. The Compose files
are rendered with placeholder values (`<DD_API_KEY>`, `<DB_PASSWORD>`), not with `.env`.

## Regenerating

Scripts that regenerate this folder keep this README: `find zz-migration-debug-output -mindepth 1 ! -name README.md
-delete`, not `rm -rf`.
