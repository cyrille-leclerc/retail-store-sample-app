# DDOT migration in Docker Compose

Dry run of "Run the OpenTelemetry Collector outside Kubernetes" in the DDOT adaptation guide
([`ddot/ADAPT-EXISTING-CONFIG.md`](https://github.com/DataDog/opentelemetry-examples/blob/main/guides/kubernetes/configuration/opentelemetry-kube-stack/ddot/ADAPT-EXISTING-CONFIG.md)),
on the [released `docker-compose.yaml`](https://github.com/aws-containers/retail-store-sample-app/releases/latest/download/docker-compose.yaml)
of release 1.6.3, on Rancher Desktop, on 2026-12-14.

## What it adds

- `src/{cart,orders,ui}/Dockerfile`: the DDOT SDK Java agent, `dd-java-agent` 1.69.1, at `/app/dd-java-agent.jar`. It
  only starts when `JAVA_TOOL_OPTIONS` adds `-javaagent:/app/dd-java-agent.jar`.
- `src/checkout/Dockerfile`: the DDOT SDK for Node.js, `dd-trace` 6.23.0, in `/opt/datadog`. It only starts when
  `NODE_OPTIONS` requires `/opt/datadog/node_modules/dd-trace/init`.
- `src/app/docker-compose.ddot.yml`: the Compose override file. It adds a `ddot-collector` service
  (`datadog/ddot-collector:7.86.0`, converter features `pprof,zpages`) and a `dd-agent` service, which the released
  compose doesn't have, for the container logs and the Datadog-specific features of the SDKs. It sets the DDOT SDK
  variables and the service identity (`OTEL_SERVICE_NAME`, `OTEL_RESOURCE_ATTRIBUTES`, `DD_SERVICE`, `DD_ENV`,
  `DD_VERSION`, and the `com.datadoghq.tags.*` labels) of the five services. catalog (Go) stays on the upstream
  OpenTelemetry SDK, which only exports traces.
- `src/app/ddot-collector/config.yaml`: the configuration of the guide's example, unchanged.

## Run it

```sh
out/compose/build.sh                       # builds retail-store-sample-<service>:1.6.3-ddot-compose
cd src/app
curl -sLO https://github.com/aws-containers/retail-store-sample-app/releases/download/v1.6.3/docker-compose.yaml
export DD_ENV=ddot-compose-dryrun DD_HOSTNAME=retail-store-compose-dryrun DB_PASSWORD=<password>
docker compose --env-file <file with DD_API_KEY and DD_SITE> -f docker-compose.yaml -f docker-compose.ddot.yml up -d
```

Generate traffic with `out/compose/traffic.sh`, which follows the flow of `src/load-generator/scenario.yml`, and
collect the snapshot with `out/compose/collect.sh` from `src/app`. On Rancher Desktop, run it from a directory under
your home directory: Rancher Desktop doesn't share `/tmp` with its VM, and a bind mount from `/tmp` becomes an empty
directory, so the DDOT Collector fails with `read /etc/otelcol/config.yaml: is a directory`.

## Snapshot

The snapshot was collected with the cart service named `cart`. `docker-compose.ddot.yml` now names it `carts`, as on
Kubernetes, where the service name is the `carts.fullname` of `src/cart/chart`, and as the hostname of the released
compose. The snapshot wasn't collected again after the rename.

`snapshot/` is what the stack ran, collected by `collect.sh`, with the secrets redacted:

- `compose-config.yaml`: the merged Compose configuration;
- `containers/<service>.txt`: per container, the image, the command, the `com.datadoghq.*` labels, the effective
  environment variables, and the startup lines of the SDK, such as `DATADOG TRACER CONFIGURATION`;
- `ddot-collector-components.txt`: the components of the DDOT Collector, including the ones that its converter added
  (`*/dd-autoconfigured`);
- `datadog-apm.md`: the APM operation names, span kinds, resources, and trace metrics in Datadog, with observations.

## What it found

- **`OTEL_SDK_DISABLED=true` turns off the DDOT SDK Java agent.** The first run set it, to keep the OpenTelemetry Spring
  Boot starter of the Java services off. `dd-java-agent` reads it too, and the Java services sent no traces and no OTLP
  metrics, without any error, and without the `DATADOG TRACER CONFIGURATION` line. The starter is already off by
  default, with `otel.sdk.disabled: true` in `application.yml`. Fixed in the guide by DataDog/opentelemetry-examples#606.
- **The released compose has no Datadog Agent.** Without one, the standard output logs of Logback (Java) and of the
  NestJS logger (checkout) don't reach Datadog. `docker-compose.ddot.yml` adds one. Also in
  DataDog/opentelemetry-examples#606.
- **checkout writes plain-text logs** unless `RETAIL_CHECKOUT_LOGGING_JSON=true`, which writes JSON lines with
  `trace_id` and `span_id`. `docker-compose.ddot.yml` sets it.
- **The Java operation names keep their Datadog names** with `DD_TRACE_OTEL_SEMANTICS_ENABLED=true`: see
  `snapshot/datadog-apm.md`. The Kubernetes dry runs of this application, with the same `dd-java-agent` 1.69.1, have
  the same names. Documented in the guide by DataDog/opentelemetry-examples#608.
- **orders didn't consume its order events:** the consumer of `orders-orders-queue` is off by default
  (`RETAIL_ORDERS_MESSAGING_RABBITMQ_CONSUMER_ENABLED`), so the snapshot has `amqp.command` publish spans and no
  `amqp.consume` or `spring.consume` span, and Data Streams Monitoring only sees the producer. `docker-compose.ddot.yml`
  now turns it on, as the `DATADOG_DATA_STREAMS_MONITORING` switch does on Kubernetes. Run again on 2026-12-14 at
  20:15 UTC: orders has `amqp.consume`, `spring.consume`, and `basic.deliver` `amqp.command` spans, with the trace
  context propagated through RabbitMQ, and the publish and deliver spans carry the `pathway.hash` tag of Data Streams
  Monitoring. See "Second run: orders consumes its order events" in `snapshot/datadog-apm.md`.
- **The cart service had another name than on Kubernetes:** `cart` in the first version of `docker-compose.ddot.yml`,
  `carts` on Kubernetes. Renamed to `carts`.

Verified in Datadog: the traces of the five services, with context propagated from ui to cart, catalog, and checkout;
the trace metrics of the `datadog` connector; the JVM runtime metrics over OTLP (`jvm.memory.used`); and the logs of
the Java services with their trace IDs.
