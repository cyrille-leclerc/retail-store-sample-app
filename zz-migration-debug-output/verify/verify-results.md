# Verification after the rollout

These checks ran on 2026-12-22 with the Datadog MCP server, on site `datadoghq.eu`, `env:retail-upstream-k8s`, under the
load of `scripts/load-generator.yaml`.

| Check | Result |
|---|---|
| Pods | All 10 application and middleware pods Running. The OpenTelemetry Collectors log no errors. |
| OTLP endpoint from `default` | `POST /v1/traces` on the `daemon` OpenTelemetry Collector returns 200. |
| Canary `ui` (21:19 UTC) | Spans arrived in Datadog after the protocol fix, at 21:26: 423 `Internal`, 60 `http.client.request`, and 39 `http.server.request`. |
| Spans of each service (30 minutes) | `ui` 13590, `checkout` 3697, `catalog` 2159, `carts` 980, `orders` 288. |
| `version` | `1.6.3` on the server spans of every service, from the image tag. |
| Host | One host, `lima-rancher-desktop-retail-store-upstream`, on every span. No `host.name` from the SDKs (`OTEL_JAVA_DISABLED_RESOURCE_PROVIDERS`, `OTEL_NODE_RESOURCE_DETECTORS`). |
| APM RED metrics (`trace.http.server.request.hits`, 20 minutes) | `catalog` 20756, `carts` 11420, `ui` 9894, `checkout` 2906, `orders` 509. They come from the `span_metrics` connector (C-16). |
| SDK metrics | `jvm.memory.used` for `ui`, `carts`, and `orders`. |
| Kubernetes metrics | `k8s.pod.cpu.usage` for every Deployment, from the `kubeletstats` receiver. |
| Logs: `source` (after 21:34 UTC) | `catalog` `go`, `checkout` `nodejs`, `orders` and `ui` `java`, `orders-rabbitmq` `rabbitmq`, `checkout-redis` `redis`, `orders-postgresql` `postgresql`. Before the C-03 annotations, every log had `source:otlp_log_ingestion` (finding F-03). |
| Logs: trace correlation | Java: the Logstash JSON lines carry `trace_id` and `span_id`, which Datadog parses. Go (`gin`) and Node.js (`Nest` logger): no trace IDs. The application loggers don't add them, and exporting the logs over OTLP would need code changes (S-14). |
| Traffic | Artillery: HTTP 200 and 303 only, no failed users. |

## Not verified

- Middleware metrics and the Prometheus metrics of the components (see `skill-findings.md`, out of scope).
- The `orders` RabbitMQ connection fails with `ACCESS_REFUSED` before and after the migration. The `orders-rabbitmq`
  Secret is empty, because neither the chart nor `src/app/helmfile.yaml` sets the credentials. This environment issue
  appears in the logs from 21:21:13 UTC, before `orders` was migrated at 21:22:26 UTC.
