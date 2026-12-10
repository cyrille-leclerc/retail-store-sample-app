# Deploy with DDOT (Datadog OpenTelemetry)

This deployment instruments the services with the DDOT SDKs, which the OpenTelemetry Operator injects, and collects
their traces, metrics, and logs with the DDOT Collector, following Datadog's guide for coding agents,
[ADAPT-EXISTING-CONFIG.md](https://github.com/DataDog/opentelemetry-examples/blob/03c7e2f39086ff43924a8d2658383416cfbfaedf/guides/kubernetes/configuration/opentelemetry-kube-stack/ddot/ADAPT-EXISTING-CONFIG.md).
The default deployment, without `DDOT_ENABLED`, is unchanged.

| Service  | Instrumentation                                                                                            | Logs (tailed from the standard output by the `daemon` DDOT Collector)               |
| -------- | ---------------------------------------------------------------------------------------------------------- | ----------------------------------------------------------------------------------- |
| ui       | DDOT SDK Java agent, injected (`inject-java`)                                                              | JSON, Spring Boot structured logging (`LOGGING_STRUCTURED_FORMAT_CONSOLE=logstash`) |
| carts    | DDOT SDK Java agent, injected (`inject-java`)                                                              | JSON, Spring Boot structured logging                                                |
| orders   | DDOT SDK Java agent, injected (`inject-java`)                                                              | JSON, Spring Boot structured logging                                                |
| checkout | DDOT SDK for Node.js, injected (`inject-nodejs`)                                                           | JSON (`RETAIL_CHECKOUT_LOG_FORMAT=json`)                                            |
| catalog  | DDOT SDK for Go, compiled with Orchestrion (`ORCHESTRION=true` build argument), configured by `inject-sdk` | JSON access log of gin (`RETAIL_CATALOG_LOG_FORMAT=json`)                           |

## 1. Install the DDOT components on the cluster

Run the OpenTelemetry Kube Stack installer with `DD_INSTALL_FLOW=ddot`, as described in
[INSTALL.md](https://github.com/DataDog/opentelemetry-examples/blob/03c7e2f39086ff43924a8d2658383416cfbfaedf/guides/kubernetes/configuration/opentelemetry-kube-stack/ddot/INSTALL.md).
Then apply the changes made to the `DatadogAgent` that it deploys, which a new run of the installer reverts:

```bash
kubectl apply -f src/app/ddot/datadog-agent.yaml
```

## 2. Build the images

The catalog image needs Orchestrion. With a local cluster that shares the Docker daemon, such as Rancher Desktop
with the Docker runtime, the images don't need a registry:

```bash
TAG=1.6.3-ddot
for s in cart orders ui checkout; do
  docker build -t public.ecr.aws/aws-containers/retail-store-sample-$s:$TAG src/$s
done
docker build --build-arg ORCHESTRION=true -t public.ecr.aws/aws-containers/retail-store-sample-catalog:$TAG src/catalog
```

The OpenTelemetry Collectors derive `service.version` from the image tag.

## 3. Deploy the services

```bash
DDOT_ENABLED=1 IMAGE_TAG=1.6.3-ddot helmfile template -f src/app/helmfile.yaml --skip-tests > /tmp/retail-store-ddot.yaml
```

`DDOT_INSTRUMENTATION=<namespace>/<name>` selects another `Instrumentation` than the installer's,
`opentelemetry-operator-system/opentelemetry-kube-stack`. Apply the rendering without its Secrets when they already
exist: the charts generate new database passwords when they render without access to the cluster. The new pod
annotations restart the databases, the broker, and the caches, which keep their data in `emptyDir` volumes and lose
it: restart the applications after them, so that they create their schemas again.
