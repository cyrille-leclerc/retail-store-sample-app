# Verification after the rollout

These checks ran on 2026-12-22 with the Datadog MCP server, on site `datadoghq.eu`, `env:retail-upstream-compose`, under
the load of `scripts/load.sh`.

| Check | Result |
|---|---|
| Containers | All services up. The services that have a health check are healthy. The OpenTelemetry Collector logs no errors or warnings. |
| Configuration | `otelcol validate` exits with 0. Every component of `otel-collector-config.datadog.yml` is in OpenTelemetry Collector Contrib 0.166.0. |
| Jaeger | It still gets the traces of `ui`, `cart`, `catalog`, `checkout`, and `orders`. The path of the e2e workflow is unchanged. |
| Spans of each service (first 2 minutes) | `ui` 862, `checkout` 381, `catalog` 176, `cart` 87, `orders` 26. |
| `version` | `1.6.3` on the server spans of every service, from `OTEL_RESOURCE_ATTRIBUTES`. |
| Host | One host, `retail-store-compose-dryrun`, from `datadog.host.name`. No `host.name` from the SDKs. |
| APM RED metrics (`trace.http.server.request.hits`, 20 minutes) | `catalog` 1713, `cart` 948, `ui` 732, `checkout` 245, `orders` 45. They come from the `span_metrics` connector. |
| Container metrics | `container.cpu.usage.total`, `container.memory.usage.total`, `container.network.io.usage.*`, and `container.blockio.*`, from `docker_stats`. |
| Host metrics | `system.cpu.time`, `system.memory.usage`, `system.filesystem.usage`, `system.disk.*`, and `system.cpu.load_average.*`, from `host_metrics`. |
| OpenTelemetry Collector metrics | `otelcol_*`, from the internal telemetry of the OpenTelemetry Collector. |
| Logs: `source` | `catalog` `go`, `checkout` `nodejs`, `ui`, `cart`, and `orders` `java`, `rabbitmq` `rabbitmq`, `mariadb` `mysql`, `redis` `redis`, `postgres` `postgresql`. The containers without labels, such as Jaeger, OpenSearch, DynamoDB Local, and the load generator, have `source:otlp_log_ingestion`, with their image name as the service. |
| Logs: trace correlation | Java: the Logstash JSON lines carry `trace_id` and `span_id`, which Datadog parses (for example `orders`, `RabbitAdmin`). Go (`gin`) and Node.js (`Nest` logger): no trace IDs, because the application loggers don't add them (S-14). |
| SDK metrics | None: `docker-compose.tracing.yml` sets `OTEL_METRICS_EXPORTER=none`, and the overlay keeps it. |
| Traffic | Artillery: HTTP 200 and 303 only, no failed users. |

## Observations

- The spans have the host tag `env:ddot-compose-dryrun` next to `env:retail-upstream-compose`. Datadog keeps the tags
  of a host name, and an earlier dry run probably used the same `datadog.host.name`. Use a new host name for each dry
  run (finding F-04).
