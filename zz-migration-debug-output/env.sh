# Variables of the Kubernetes dry run. DD_API_KEY came from a local file, in a subshell, and isn't recorded.
export DD_INSTALL_FLOW=upstream
export K8S_CLUSTER_TYPE=other
export K8S_CLUSTER_NAME=retail-store-upstream
export DEPLOYMENT_ENVIRONMENT_NAME=retail-upstream-k8s
export DD_SITE=datadoghq.eu
export DD_INSTRUMENTATION_TELEMETRY_ENABLED=false
export TESTING_BASE_URL=https://raw.githubusercontent.com/DataDog/opentelemetry-examples/ecf23a04/guides/kubernetes/configuration/opentelemetry-kube-stack
export OTEL_INSTRUMENTATION=opentelemetry-operator-system/opentelemetry-kube-stack
