# Findings about the guide and its installer

The dry run tested `ADAPT-EXISTING-CONFIG.md` and `ddot/install` of DataDog/opentelemetry-examples#622, at `ecf23a04`,
with upstream components only, on Kubernetes.

| ID | Severity | Finding | Evidence | Suggested fix |
|---|---|---|---|---|
| F-01 | High | The published installer `v0.1.1` breaks the applications that use the OpenTelemetry Spring Boot starter. It downloads `upstream/values.yaml` from the `v0.1.1` tag, which has no `instrumentation.propagators`. The OpenTelemetry Kube Stack Helm chart then writes its default list, including `b3`, `jaeger`, `xray`, and `ottrace`, and the starter 2.17.0 fails at startup with `Unrecognized value for otel.propagators: b3`. `main` has the same gap. | The first install, at 21:03 UTC. `ui` crash-looped until the installer ran again with `TESTING_BASE_URL` at `ecf23a04` (21:16 UTC). | Merge #622, which sets `instrumentation.propagators` to `tracecontext,baggage` (O-04), then tag a new installer release. |
| F-02 | Medium | S-03 says that the OpenTelemetry Spring Boot starter defaults to `http/protobuf` and needs no override. That's wrong when `OTEL_JAVA_GLOBAL_AUTOCONFIGURE_ENABLED=true`. The first call to `GlobalOpenTelemetry.get()`, here from Microsoft Kiota, then builds a second SDK with Java SDK autoconfigure, which defaults to `grpc` ([opentelemetry-java#6796](https://github.com/open-telemetry/opentelemetry-java/issues/6796), [opentelemetry-java-instrumentation#13024](https://github.com/open-telemetry/opentelemetry-java-instrumentation/issues/13024)). | `verify/spring-starter-global-sdk-experiment.md`: `GrpcExporter` errors on port 4318, which stop with the flag removed. Kiota spans disappear too. | Set `OTEL_EXPORTER_OTLP_PROTOCOL=http/protobuf` once, in `instrumentation.env` of `values.yaml.tmpl`: the `Instrumentation` endpoint is always OTLP/HTTP on port 4318. The Java SDK autoconfigure, the .NET SDK (`AddOtlpExporter`), and the Python distro default to `grpc`. This setting also replaces the Node.js workaround in `instrumentation.nodejs.env`. In S-03, document the starter case. |
| F-03 | Medium | The coding agent skipped the `datadog.log.source` and middleware `service.name` annotations of C-03 in its first pass. Every log then had `source:otlp_log_ingestion`, and the RabbitMQ, PostgreSQL, and Redis logs showed under `orders` and `checkout`. Verification caught it. | `log-source-annotations` in `rollout-times.env`. Before that change, all logs had `source:otlp_log_ingestion`. | In the verification steps, add a check: logs with `source:otlp_log_ingestion`, or middleware logs under the service of an application, mean that C-03 isn't applied. |
| F-04 | Low | The installer writes the files that it downloads into its own folder, over the files of a local checkout. When it runs again, it prints `AlreadyExists` and `INSTALLATION FAILED: cannot reuse a name` for cert-manager, but exits with 0. The chart's NOTES print a deprecation warning for `resourcedetection/env`, although the values use `resource_detection/env`. | Second run of the installer, at 21:16 UTC. | Download to a temporary folder. Skip cert-manager when its release exists. The chart's warning belongs to the OpenTelemetry Kube Stack Helm chart. |
| F-05 | Info | The `instrumentation.opentelemetry.io/inject-sdk` annotation only injects `spec.env` of the `Instrumentation`, not its language sections, as S-14 says. The charts therefore set `OTEL_JAVA_DISABLED_RESOURCE_PROVIDERS`, `OTEL_NODE_RESOURCE_DETECTORS`, and `OTEL_LOGS_EXPORTER` in the containers. | `after/cluster/runtime-env.txt` | None: the guide is right. |
| F-06 | Info | `src/load-generator`: the Pod example of the application fails with `Invalid duration for phase: 0`. `run-docker.sh` passes `--overrides`, which works. | First load generator run. | Application issue, outside the guide. |

## Out of scope

- The EKS path of `terraform/eks/default/`, which installs the ADOT add-on and its own `Instrumentation`, isn't changed or
  tested.
- Middleware metrics (C-12): MySQL, PostgreSQL, RabbitMQ, and Redis keep their logs only. The credentials of their
  receivers would come from the Secrets of the charts. The guide links the Datadog OpenTelemetry integration pages
  instead of giving receiver configurations.
- The Prometheus metrics that the components expose with `prometheus.io/scrape` annotations aren't collected. Nothing
  scrapes them in the baseline cluster either, so C-12 reports them as `skipped`.
