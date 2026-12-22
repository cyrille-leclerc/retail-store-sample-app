# Spring Boot starter: why OTEL_EXPORTER_OTLP_PROTOCOL is needed

This experiment ran on the `ui` Deployment on 2026-12-22, with Spring Boot starter 2.17.0 and the endpoint on the
OTLP/HTTP port 4318.

| Run (UTC) | `OTEL_JAVA_GLOBAL_AUTOCONFIGURE_ENABLED` | `OTEL_EXPORTER_OTLP_PROTOCOL` | Export errors | ui spans in Datadog |
|---|---|---|---|---|
| 21:19 (first canary) | `true` | unset | `GrpcExporter`: "OTLP exporter endpoint port is likely incorrect" | Only the starter's spans |
| 21:26–21:33 | `true` | `http/protobuf` | None | 6650 `Internal` (Kiota), 952 okhttp client, 256 server |
| 21:36–21:38 (`kubectl set env ... -`) | unset | unset | None | 24 okhttp client, 7 server, no Kiota spans |

The starter builds its SDK with `AutoConfiguredOpenTelemetrySdk` and an `http/protobuf` default. It doesn't register that
SDK as `GlobalOpenTelemetry`.

With `OTEL_JAVA_GLOBAL_AUTOCONFIGURE_ENABLED=true`, the first call to `GlobalOpenTelemetry.get()` builds a second SDK
with plain Java SDK autoconfigure. Here, Microsoft Kiota makes that call. The Java SDK autoconfigure protocol defaults to
`grpc` ([open-telemetry/opentelemetry-java#6796](https://github.com/open-telemetry/opentelemetry-java/issues/6796)). A
maintainer gave the same diagnosis in
[open-telemetry/opentelemetry-java-instrumentation#13024](https://github.com/open-telemetry/opentelemetry-java-instrumentation/issues/13024),
which was closed as stale.

The application sets the flag on purpose, in `terraform/eks/default/opentelemetry.tf`, to get the Kiota spans. So the dry
run keeps the flag and sets `OTEL_EXPORTER_OTLP_PROTOCOL=http/protobuf`. At the end of the experiment, `ui` was restored
with `ONLY=ui deploy.sh . upgrade`.
