# Verification results

`verify-otel` of the `dd-apm` `docker-otel` skills, after the rollout of the five services (2026-12-16, 17:57 to
18:12 UTC). Datadog site `datadoghq.eu`, environment `retail-dryrun`, host `lima-rancher-desktop`.

| Step | Check | Result |
|---|---|---|
| 1 | One SDK per service, with all the DDOT SDK activation settings, the endpoint, and the identity | **Pass.** `dd-java-agent` 1.69.1 (`ui`, `cart`, `orders`), `dd-trace` 6.27.0 (`checkout`), `dd-trace-go` v2.12.0 with Orchestrion v1.15.0 (`catalog`): OTLP to `ddot-collector:4318`, `DD_AGENT_HOST=dd-agent`, `service.version=1.6.3`, `deployment.environment.name=retail-dryrun` (`env/after/`, `sdk-startup/after/`). The OpenTelemetry Spring Boot starter stays off; `main.ts` and `main.go` start the upstream SDK only without a DDOT SDK |
| 2 | The application works, no new errors | **Pass.** Load generator, 2 virtual users for 180 s: 6,480 requests, all 200 or 303, no failed virtual user, the same as the baseline (`after/load-generator.log`). Errors: only the AWS region exception of `ui`, already in the baseline, and a `connection refused` to `dd-agent` during the restart of the Docker engine |
| 3 | The DDOT Collector receives each signal | **Pass.** No export error since its last start; `health_check` returns `Server available` (`after/ddot-collector.log`) |
| 4 | Traces | **Pass.** The five services, with the host `lima-rancher-desktop` and `version:1.6.3`; one trace across `ui`, `catalog`, `cart`, `checkout`, and `orders` |
| 4 | APM trace metrics | **Pass**, see finding 14: `trace.netty.request.hits` (`ui`), `trace.servlet.request.hits` and `trace.spring.handler.hits` (`cart`, `orders`), `trace.http.server.request.hits` (`catalog`, `checkout`) |
| 4 | Container logs | **Pass after two fixes** (findings 15 and 16): the logs of all the services, with their service identity; the Java JSON logs with their message, level, and `trace_id` |
| 4 | Runtime metrics | **Pass**, with finding 7: `jvm.memory.used` (Java) and `v8js.memory.heap.used` (Node.js) over OTLP; `runtime.go.*` (Go) through DogStatsD |
| 4 | Host and container metrics | **Pass.** `system.cpu.utilization`, `container.cpu.usage` of the Compose containers |
| 5 | One trace tree per request | **Pass after a fix** for `catalog` (finding 6); `cart` and `orders` have two server spans per request (finding 14) |
| 5 | One copy of each log line | **Pass.** No OTLP logs from the services: the Java and Go SDKs export only the OpenTelemetry Logs API logs, and `checkout` runs with `DD_LOGS_OTEL_ENABLED=false`. The skill's check doesn't work when the DDOT Collector collects the logs (finding 17) |
| 5 | No metric series reported twice | **Pass.** The Datadog Agent runs with `DD_CONTAINER_EXCLUDE_METRICS: "name:.*"` |
| 6 | Fleet Automation | **Untested** |
| — | The repository's trace assertions against Jaeger | **3 of 8 fail**, on upstream span names and database attributes (finding 19, `after/assert-traces.log`); 8 of 8 before |
| — | Memory of the Java services | `ui` 246 to 584 MiB (76% of the new 768m limit), `cart` 323 to 588 MiB, `orders` 310 to 516 MiB (finding 18) |
