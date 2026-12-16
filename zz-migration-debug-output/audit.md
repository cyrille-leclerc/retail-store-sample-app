# Audit (docker-otel adapt-otel, Step 2)

Guide revision `5d04e676726d37fc26f050439b85c0acaf34ccd7`, rules that "Run the OpenTelemetry Collector outside
Kubernetes" selects. Skill: datadog-labs/agent-skills#272 at `ecaa7e2`.

## Baseline (before)

- 13 containers healthy (`before/compose-ps.txt`). Load generator, 3 minutes, 2 virtual users: 6,480 requests, all
  200 or 303, 0 failed virtual users (`before/load-generator.log`).
- Trace assertions of the repository (`src/e2e/scripts/assert-traces.sh`, Jaeger): 8 of 8 pass
  (`before/assert-traces.log`).
- Errors: one pre-existing `SdkClientException: Unable to load region` in `ui` at startup; none elsewhere
  (`before/errors.txt`).
- Datadog: nothing from this application before the migration.
- Docker host: Rancher Desktop (`lima-rancher-desktop`, arm64), default runtime `runc` (no APM Instrumentation). The
  same Docker engine runs a local Kubernetes cluster with a Datadog Agent DaemonSet, hostname `lima-rancher-desktop`.

## Findings

| Rule | Component | Status | Change needed |
|---|---|---|---|
| C-01 | OpenTelemetry Collector | to apply | Replace `otel/opentelemetry-collector-contrib:0.102.0` with the DDOT Collector (`datadog/ddot-collector:7.86.0`), exporting to Datadog with the `datadog` exporter; keep the Jaeger export as a secondary exporter (the repository's trace assertions use it) |
| C-02 | DDOT Collector | to apply | Datadog connector before any sampling |
| C-04 | DDOT Collector | already satisfied | New configuration has no `env` detector |
| C-06 | DDOT Collector | to apply | Delta temporality from the SDKs (`OTEL_EXPORTER_OTLP_METRICS_TEMPORALITY_PREFERENCE=delta`); the Jaeger exporter stays on the traces pipeline only |
| C-07 | DDOT Collector | to apply | `datadog` extension (Fleet Automation) |
| C-08 | DDOT Collector | to apply | Internal metrics through their own OTLP reader |
| C-09 | DDOT Collector | to apply | OTLP over gRPC and HTTP (today HTTP only) |
| C-11 | DDOT Collector, services | to apply | `deployment.environment.name`: none set today; needs a value |
| converter | DDOT Collector | to apply | `DD_OTELCOLLECTOR_CONVERTER_FEATURES=pprof,zpages` (workaround, OTEL-3513) |
| S-01 | all services | to apply | DDOT SDK activation settings of `instrumentation.env` |
| S-02 | all services | to apply | `DD_AGENT_HOST` to a Datadog Agent (none today) |
| S-03 | `checkout` | to apply | The overlay sets `OTEL_EXPORTER_OTLP_PROTOCOL=http/protobuf` for all; the DDOT SDK for Node.js exports traces over HTTP/JSON only: don't force protobuf for `checkout` traces |
| S-04 | all services | to apply | Metrics are off today (`OTEL_METRICS_EXPORTER=none`): remove it, delta temporality |
| S-05 | all services | to apply | OpenTelemetry semantics (`DD_TRACE_OTEL_SEMANTICS_ENABLED=true`, part of S-01) |
| S-06 | all services | skipped | No optional Datadog feature in use |
| S-07 | Java, Node.js, Go | to apply | Java and Node.js runtime metrics over OTLP; Go through DogStatsD to the Datadog Agent (the OTLP import workaround isn't verified end to end) |
| S-09 | `ui`, `cart`, `orders` | to apply | Add `dd-java-agent` 1.69.1, pinned, to the images; remove `OTEL_SDK_DISABLED=false` from the overlay (the DDOT SDK Java agent reads it; `application.yml` already disables the starter) |
| S-10 | all services | to apply | Plain-text logs on the standard output, collected by nobody today: a Datadog Agent collects them; JSON with the trace IDs |
| S-11 | all services | to apply | `OTEL_SERVICE_NAME` exists; add `deployment.environment.name` and `service.version` to `OTEL_RESOURCE_ATTRIBUTES`, and the Unified Service Tagging Docker labels |
| S-13 | — | skipped | No Datadog SDK today (starting point: upstream OpenTelemetry) |
| Adapt applications, step 1 | `ui` | to apply | `OkHttpTelemetry.builder(openTelemetry)` in `StoreServices.java`: under the DDOT SDK Java agent, a second client span per call |
| Adapt applications, step 1 | `cart`, `orders` | to apply | `opentelemetry-aws-sdk-2.2-autoconfigure`: a second span next to each AWS SDK call |
| Adapt applications | `checkout` | to apply | `tracing.ts` starts the upstream `NodeSDK`: start it only when no DDOT SDK is loaded (`global._ddtrace`) |
| O-06, Known gaps | `catalog` | to apply | Orchestrion with the DDOT SDK for Go; `otelgin` and the OpenTelemetry API spans aren't bridged before `dd-trace-go` v2.13.0 |
| Runtime minimum | `checkout` | to apply | Node.js 20 (`nodejs20`): below the DDOT SDK for Node.js 6.x |
| Memory | `ui` | to apply | `mem_limit: 512m` with `-XX:MaxRAMPercentage=75`; the DDOT SDK Java agent adds non-heap memory (estimate, not measured: about 100 to 150 MiB) |

## Decisions (approved 2026-12-16)

| # | Decision | Applied |
|---|---|---|
| 1 | Environment | `retail-dryrun` (`deployment.environment.name`, `DD_ENV`) |
| 2 | Collection | The DDOT Collector collects the container logs (`receiver_creator` with `docker_observer` and `filelog`), the container metrics (`docker_stats`), and the host metrics (`host_metrics`), as the `daemon` OpenTelemetry Collector of Kubernetes level 1. A Datadog Agent runs next to it only for the DDOT SDK add-ons (log collection and process collection off). **Beyond the guide**, whose Compose section collects the logs with a Datadog Agent: a finding about the method |
| 3 | Java | DDOT SDK Java agent (`dd-java-agent` 1.69.1, pinned) in the images; `OTEL_SDK_DISABLED` removed from the overlay; `OkHttpTelemetry` and the AWS SDK instrumentation registered only when the starter runs |
| 4 | `checkout` | Node.js 22 and `dd-trace` 6.27.0; the upstream `NodeSDK` started only without a DDOT SDK; no forced protobuf for its traces |
| 5 | `catalog` | Orchestrion v1.15.0 with `dd-trace-go` v2.12.0, selected at build time; `otelgin` spans not bridged (known gap); runtime metrics through DogStatsD |
| 6 | Logs | JSON with the trace IDs (Spring Boot structured logging) |
| 7 | `ui` memory | `mem_limit` 512m to 768m, checked with `docker stats` after the switch |
| 8 | Where | In place, in `docker-compose.tracing.yml` (dry-run playbook); the skill's override file is a finding about the skill |
