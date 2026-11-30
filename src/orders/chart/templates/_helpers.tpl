{{/* vim: set filetype=mustache: */}}
{{/*
Expand the name of the chart.
*/}}
{{- define "orders.name" -}}
{{- default "orders" .Values.nameOverride | trunc 63 | trimSuffix "-" }}
{{- end }}

{{/*
Create a default fully qualified app name.
We truncate at 63 chars because some Kubernetes name fields are limited to this (by the DNS naming spec).
If release name contains chart name it will be used as a full name.
*/}}
{{- define "orders.fullname" -}}
{{- if .Values.fullnameOverride }}
{{- .Values.fullnameOverride | trunc 63 | trimSuffix "-" }}
{{- else }}
{{- $name := default "orders" .Values.nameOverride }}
{{- if contains $name .Release.Name }}
{{- .Release.Name | trunc 63 | trimSuffix "-" }}
{{- else }}
{{- printf "%s-%s" .Release.Name $name | trunc 63 | trimSuffix "-" }}
{{- end }}
{{- end }}
{{- end }}

{{/*
Create chart name and version as used by the chart label.
*/}}
{{- define "orders.chart" -}}
{{- printf "%s-%s" "orders" .Chart.Version | replace "+" "_" | trunc 63 | trimSuffix "-" }}
{{- end }}

{{/*
Common labels
*/}}
{{- define "orders.labels" -}}
helm.sh/chart: {{ include "orders.chart" . }}
{{ include "orders.selectorLabels" . }}
{{- if .Chart.AppVersion }}
app.kubernetes.io/version: {{ .Chart.AppVersion | quote }}
{{- end }}
app.kubernetes.io/managed-by: {{ .Release.Service }}
{{- end }}

{{/*
Selector labels
*/}}
{{- define "orders.selectorLabels" -}}
app.kubernetes.io/name: {{ include "orders.name" . }}
app.kubernetes.io/instance: {{ .Release.Name }}
app.kubernetes.io/component: service
app.kubernetes.io/owner: retail-store-sample
{{- end }}

{{/*
Create the name of the service account to use
*/}}
{{- define "orders.serviceAccountName" -}}
{{- if .Values.serviceAccount.create }}
{{- default (include "orders.fullname" .) .Values.serviceAccount.name }}
{{- else }}
{{- default "default" .Values.serviceAccount.name }}
{{- end }}
{{- end }}

{{/*
Create the name of the config map to use
*/}}
{{- define "orders.configMapName" -}}
{{- if .Values.configMap.create }}
{{- default (include "orders.fullname" .) .Values.configMap.name }}
{{- else }}
{{- default "default" .Values.configMap.name }}
{{- end }}
{{- end }}


{{/* podAnnotations */}}
{{- define "orders.podAnnotations" -}}
{{- if or .Values.metrics.enabled .Values.podAnnotations }}
{{- $podAnnotations := .Values.podAnnotations}}
{{- $metricsAnnotations := .Values.metrics.podAnnotations}}
{{- $allAnnotations := merge $podAnnotations $metricsAnnotations }}
{{- toYaml $allAnnotations }}
{{- end }}
{{- end -}}

{{- define "orders.postgresql.fullname" -}}
{{- include "orders.fullname" . }}-postgresql
{{- end -}}

{{/*
Common labels for postgresql
*/}}
{{- define "orders.postgresql.labels" -}}
helm.sh/chart: {{ include "orders.chart" . }}
{{ include "orders.postgresql.selectorLabels" . }}
{{- if .Chart.AppVersion }}
app.kubernetes.io/version: {{ .Chart.AppVersion | quote }}
{{- end }}
app.kubernetes.io/managed-by: {{ .Release.Service }}
{{- end }}

{{/*
Selector labels for postgresql
*/}}
{{- define "orders.postgresql.selectorLabels" -}}
app.kubernetes.io/name: {{ include "orders.fullname" . }}
app.kubernetes.io/instance: {{ .Release.Name }}
app.kubernetes.io/component: postgresql
app.kubernetes.io/owner: retail-store-sample
{{- end }}

{{- define "getOrGeneratePass" }}
{{- $len := (default 16 .Length) | int -}}
{{- $obj := (lookup "v1" .Kind .Namespace .Name).data -}}
{{- if $obj }}
{{- index $obj .Key -}}
{{- else if (eq (lower .Kind) "secret") -}}
{{- randAlphaNum $len | b64enc -}}
{{- else -}}
{{- randAlphaNum $len -}}
{{- end -}}
{{- end }}

{{- define "orders.postgresql.password" -}}
{{- if not (empty .Values.app.persistence.secret.password) -}}
    {{- .Values.app.persistence.secret.password | b64enc -}}
{{- else -}}
    {{- include "getOrGeneratePass" (dict "Namespace" .Release.Namespace "Kind" "Secret" "Name" .Values.app.persistence.secret.name "Key" "RETAIL_ORDERS_PERSISTENCE_PASSWORD") -}}
{{- end -}}
{{- end -}}

{{- define "orders.postgresql.endpoint" -}}
{{- if .Values.postgresql.create -}}
{{ include "orders.postgresql.fullname" . }}:{{ .Values.postgresql.service.port }}
{{- else }}
{{- .Values.app.persistence.endpoint -}}
{{- end -}}
{{- end -}}

{{- define "orders.rabbitmq.fullname" -}}
{{- include "orders.fullname" . }}-rabbitmq
{{- end -}}

{{/*
Common labels for rabbitmq
*/}}
{{- define "orders.rabbitmq.labels" -}}
helm.sh/chart: {{ include "orders.chart" . }}
{{ include "orders.rabbitmq.selectorLabels" . }}
{{- if .Chart.AppVersion }}
app.kubernetes.io/version: {{ .Chart.AppVersion | quote }}
{{- end }}
app.kubernetes.io/managed-by: {{ .Release.Service }}
{{- end }}

{{/*
Selector labels for rabbitmq
*/}}
{{- define "orders.rabbitmq.selectorLabels" -}}
app.kubernetes.io/name: {{ include "orders.fullname" . }}
app.kubernetes.io/instance: {{ .Release.Name }}
app.kubernetes.io/component: rabbitmq
app.kubernetes.io/owner: retail-store-sample
{{- end }}

{{- define "orders.rabbitmq.addresses" -}}
{{- if .Values.rabbitmq.create -}}
{{ include "orders.rabbitmq.fullname" . }}:{{ .Values.rabbitmq.service.amqp.port }}
{{- else }}
{{- join "," .Values.app.messaging.rabbitmq.addresses }}
{{- end -}}
{{- end -}}
{{/*
The RabbitMQ user of orders: the configured one, or "orders" when the chart creates RabbitMQ, which then creates this
user with the generated password. Without it, orders connects with a blank user, which RabbitMQ refuses.
*/}}
{{- define "orders.rabbitmq.username" -}}
{{- if .Values.app.messaging.rabbitmq.secret.username -}}
{{- .Values.app.messaging.rabbitmq.secret.username -}}
{{- else if .Values.rabbitmq.create -}}
orders
{{- end -}}
{{- end -}}

{{- define "orders.rabbitmq.password" -}}
{{- if not (empty .Values.app.messaging.rabbitmq.secret.password) -}}
    {{- .Values.app.messaging.rabbitmq.secret.password | b64enc -}}
{{- else -}}
    {{- include "getOrGeneratePass" (dict "Namespace" .Release.Namespace "Kind" "Secret" "Name" .Values.app.messaging.rabbitmq.secret.name "Key" "RETAIL_ORDERS_MESSAGING_RABBITMQ_PASSWORD") -}}
{{- end -}}
{{- end -}}

{{/*
The PostgreSQL check of the Datadog Agent, with Database Monitoring: https://docs.datadoghq.com/database_monitoring/setup_postgres/selfhosted/
*/}}
{{- define "orders.postgresql.datadogCheck" -}}
{{- $secret := printf "%s-datadog" (include "orders.postgresql.fullname" .) -}}
{"postgres": {"instances": [{"dbm": true, "host": "%%host%%", "port": 5432, "dbname": "{{ .Values.app.persistence.database }}", "username": "datadog", "password": "ENC[k8s_secret@{{ .Release.Namespace }}/{{ $secret }}/password]"}]}}
{{- end -}}

{{- define "orders.postgresql.datadogArgs" -}}
- -c
- shared_preload_libraries=pg_stat_statements
- -c
- track_activity_query_size=4096
- -c
- pg_stat_statements.track=ALL
- -c
- pg_stat_statements.max=10000
- -c
- track_io_timing=on
{{- end -}}
