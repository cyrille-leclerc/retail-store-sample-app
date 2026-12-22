# Dry run: upstream OpenTelemetry components on Docker Compose

> [!NOTE]
> This folder holds the debug data of the dry run and isn't part of the change. Nothing in the application reads it.
> The change is in `src/app/docker-compose.datadog.yml`, `src/app/otel-collector-config.datadog.yml`, and `README.md`.

## Setup

- **Method:** [`ADAPT-EXISTING-CONFIG.md`](https://github.com/DataDog/opentelemetry-examples/blob/ecf23a04/guides/kubernetes/configuration/opentelemetry-kube-stack/ddot/ADAPT-EXISTING-CONFIG.md)
  of DataDog/opentelemetry-examples#622, at `ecf23a04`, followed by a coding agent. Upstream components only: the
  upstream OpenTelemetry SDKs of the application and the OpenTelemetry Collector Contrib 0.166.0. No Datadog Agent.
  Outside Kubernetes, the guide gives no rules for upstream components. This dry run adapts the Kubernetes rules C-03,
  C-11, C-15, C-16, and S-14, and the Compose log collection of the guide (finding F-01).
- **Docker host:** the Docker Engine 29.9.2 of Rancher Desktop, Alpine Linux 3.24, aarch64, with Docker Compose 5.7.0.
- **Datadog:** site `datadoghq.eu`, with `deployment.environment.name=retail-upstream-compose` and
  `datadog.host.name=retail-store-compose-dryrun`.
- **Application:** retail store 1.6.3 (`d7a380b`), with the Compose files `src/app/docker-compose.yml`,
  `compose.override.yaml`, and `docker-compose.tracing.yml`. The tracing overlay already runs these upstream
  OpenTelemetry SDKs, plus an OpenTelemetry Collector Contrib 0.102.0 that exports to Jaeger 1.57:
  - the OpenTelemetry Spring Boot starter 2.17.0 for `ui`, `cart`, and `orders`;
  - the `NodeSDK` for `checkout`;
  - the Go SDK, traces only, for `catalog`.
- **Traffic:** `scripts/load.sh`, the Artillery scenario of `src/load-generator`, 1 user per second against `ui:8080`,
  in the Compose network.

## Folder map

| Path | Content |
|---|---|
| `before/` | The environment of each application container (`runtime-env.txt`), the services that Jaeger sees, and `docker compose config` with placeholder secrets (`rendered/compose.yaml`) |
| `after/` | The same captures after the migration, and the status of the Compose services |
| `diff/` | The source diff, and the diffs of the rendered Compose configuration and of the runtime environment |
| `verify/verify-results.md` | The checks after the rollout, and their results |
| `skill-findings.md` | The findings about the guide |
| `env.sh`, `rollout-times.env` | The variables of the dry run, and the time of each step |
| `scripts/` | `compose.sh` runs the Compose stack before or after the migration, `load.sh` starts the load generator, and `local-deviations.yml` holds the local deviations |

## Local deviations

`scripts/local-deviations.yml` applies these deviations to this Docker host only, not to the change:

- It uses the published images `public.ecr.aws/aws-containers/retail-store-sample-<component>:1.6.3`, instead of
  building them.
- It publishes `ui` on port 8890, because another local process uses port 8888.

The Compose project is `retail-upstream`. `DB_PASSWORD` and `DD_API_KEY` came from local files, in a subshell, and
aren't recorded.

## Rollback

Run the stack without `docker-compose.datadog.yml`, or revert the commit of the change. The tracing overlay and its
Jaeger export stay as they are on the base branch.
