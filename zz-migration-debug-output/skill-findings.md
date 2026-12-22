# Findings about the guide

The dry run tested `ADAPT-EXISTING-CONFIG.md` of DataDog/opentelemetry-examples#622, at `ecf23a04`, with upstream
components only, on Docker Compose.

OTEL-3548 tracks the upstream rules for Docker Compose that F-01 to F-05 ask for.

| ID | Severity | Finding | Evidence | Suggested fix |
|---|---|---|---|---|
| F-01 | Medium | Outside Kubernetes, the guide gives no rules for upstream components: it says to report the migration as blocked and ask the user. The user asked for upstream components. So this dry run adapted the Kubernetes rules: C-15 for the `otlp_http` export to Datadog's OTLP intake, C-16 for the `span_metrics` connector before sampling, and S-14 for the SDKs. It also adapted the guide's Compose log collection (`receiver_creator`, `docker_observer`, `file_log`) and its `docker_stats` and `host_metrics` receivers. | `src/app/otel-collector-config.datadog.yml` | Write the upstream Compose rules: the OpenTelemetry Collector Contrib configuration of `upstream/values.yaml` without the Kubernetes components, plus the Docker receivers. |
| F-02 | Low | The rules that apply outside Kubernetes list S-01 to S-13, which are DDOT SDK rules, and not S-14, which covers the upstream OpenTelemetry SDKs. Its parts that don't depend on Kubernetes still apply, such as the host detectors, `OTEL_LOGS_EXPORTER=none` when the logs are tailed, and the Logstash JSON format for Java. | The section on hosts outside Kubernetes | Add S-14 to that list. |
| F-03 | Low | The Compose log collection of the guide reads the `com.datadoghq.tags.service`, `com.datadoghq.tags.env`, and `com.datadoghq.tags.version` labels, which are specific to Datadog, even in a setup without any Datadog component. | `x-otel-labels` in `src/app/docker-compose.datadog.yml` | For the upstream path, read neutral labels, such as `resource.opentelemetry.io/service.name`, as the `datadog.log.source` label already does. |
| F-04 | Low | No rule names the Docker host on the upstream path. Without the Datadog Agent, the `host_metrics` and `docker_stats` receivers need a `datadog.host.name` that matches the host name of the spans. This dry run sets it from `DATADOG_HOST_NAME`. Datadog keeps the tags of a host name: the spans got `env:ddot-compose-dryrun`, probably from an earlier dry run with the same host name. | `resource/global` in `otel-collector-config.datadog.yml`. `verify/verify-results.md`, Observations. | Add the rule, and say that a reused host name keeps its old host tags. |
| F-05 | Low | The playbook says to change the original files in place. This dry run adds the opt-in overlay `docker-compose.datadog.yml` instead. The e2e workflow (`.github/workflows/e2e-test.yml`) runs the tracing overlay without `DD_API_KEY`, and an in-place change would make the OpenTelemetry Collector fail there, because `${DD_API_KEY:?}` stops Compose when the variable is unset. The overlay only holds the additions. | `src/app/docker-compose.datadog.yml` | In the guide, say how to keep a Compose CI without Datadog credentials working. |
| F-06 | Info | The overlay changes the image of the OpenTelemetry Collector Contrib from 0.102.0 to 0.166.0: the guide's component names, such as `file_log`, `span_metrics`, `host_metrics`, and `otlp_http`, need a recent version. | `otel-collector` in `docker-compose.datadog.yml` | None. |
| F-07 | Info | The tracing overlay already sets `OTEL_EXPORTER_OTLP_PROTOCOL=http/protobuf`, which the Java services need. Their `OTEL_JAVA_GLOBAL_AUTOCONFIGURE_ENABLED=true` builds a second SDK with Java SDK autoconfigure, which defaults to `grpc`. See finding F-02 of the Kubernetes dry run. | `before/runtime-env.txt` | Set the protocol explicitly whenever the endpoint is OTLP/HTTP. |

## Out of scope

- Middleware metrics (C-12) for MySQL, PostgreSQL, RabbitMQ, and Redis, and the Prometheus metrics of the components.
- The SDK metrics: the tracing overlay turns them off with `OTEL_METRICS_EXPORTER=none`, and the dry run keeps this
  explicit choice of the application.
