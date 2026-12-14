{{/*
Expand the name of the chart.
*/}}
{{- define "fulcio.name" -}}
{{- default .Chart.Name .Values.nameOverride | trunc 63 | trimSuffix "-" }}
{{- end }}

{{/*
Create a default fully qualified app name.
We truncate at 63 chars because some Kubernetes name fields are limited to this (by the DNS naming spec).
If release name contains chart name it will be used as a full name.
*/}}
{{- define "fulcio.fullname" -}}
{{- if .Values.server.fullnameOverride -}}
{{- .Values.server.fullnameOverride | trunc 63 | trimSuffix "-" -}}
{{- else -}}
{{- $name := default .Chart.Name .Values.nameOverride -}}
{{- if contains $name .Release.Name -}}
{{- printf "%s-%s" .Release.Name .Values.server.name | trunc 63 | trimSuffix "-" -}}
{{- else -}}
{{- printf "%s-%s-%s" .Release.Name $name .Values.server.name | trunc 63 | trimSuffix "-" -}}
{{- end -}}
{{- end -}}
{{- end -}}

{{/*
Define the raw fulcio.namespace template if set with forceNamespace or .Release.Namespace is set
*/}}
{{- define "fulcio.rawnamespace" -}}
{{- if .Values.forceNamespace -}}
{{ print .Values.forceNamespace }}
{{- else -}}
{{ print .Release.Namespace }}
{{- end -}}
{{- end -}}

{{/*
Create a fully qualified createcerts name.
We truncate at 63 chars because some Kubernetes name fields are limited to this (by the DNS naming spec).
*/}}
{{- define "fulcio.createcerts.fullname" -}}
{{- if .Values.createcerts.fullnameOverride -}}
{{- .Values.createcerts.fullnameOverride | trunc 63 | trimSuffix "-" -}}
{{- else -}}
{{- $name := default .Chart.Name .Values.nameOverride -}}
{{- if contains $name .Release.Name -}}
{{- printf "%s-%s" .Release.Name .Values.createcerts.name | trunc 63 | trimSuffix "-" -}}
{{- else -}}
{{- printf "%s-%s-%s" .Release.Name $name .Values.createcerts.name | trunc 63 | trimSuffix "-" -}}
{{- end -}}
{{- end -}}
{{- end -}}

{{/*
Define the fulcio.namespace template if set with forceNamespace or .Release.Namespace is set
*/}}
{{- define "fulcio.namespace" -}}
{{ printf "namespace: %s" (include "fulcio.rawnamespace" .) }}
{{- end -}}

{{/*
Create the name of the service account to use for the createcerts component
*/}}
{{- define "fulcio.serviceAccountName.createcerts" -}}
{{- if .Values.createcerts.serviceAccount.create -}}
    {{ default (include "fulcio.createcerts.fullname" .) .Values.createcerts.serviceAccount.name }}
{{- else -}}
    {{ default "default" .Values.createcerts.serviceAccount.name }}
{{- end -}}
{{- end -}}


{{/*
Create chart name and version as used by the chart label.
*/}}
{{- define "fulcio.chart" -}}
{{- printf "%s-%s" .Chart.Name .Chart.Version | replace "+" "_" | trunc 63 | trimSuffix "-" }}
{{- end }}

{{/*
Common labels
*/}}
{{- define "fulcio.labels" -}}
helm.sh/chart: {{ include "fulcio.chart" . }}
{{ include "fulcio.selectorLabels" . }}
{{- if .Chart.AppVersion }}
app.kubernetes.io/version: {{ .Chart.AppVersion | quote }}
{{- end }}
app.kubernetes.io/managed-by: {{ .Release.Service }}
{{- end }}

{{/*
Selector labels
*/}}
{{- define "fulcio.selectorLabels" -}}
app.kubernetes.io/name: {{ include "fulcio.name" . }}
app.kubernetes.io/instance: {{ .Release.Name }}
{{- end }}

{{/*
Server selector labels
*/}}
{{- define "fulcio.server.selectorLabels" -}}
{{ include "fulcio.selectorLabels" . }}
app.kubernetes.io/component: {{ .Values.server.name | default "server" }}
{{- end }}

{{/*
Create the name of the service account to use
*/}}
{{- define "fulcio.serviceAccountName" -}}
{{- if .Values.server.serviceAccount.create }}
{{- default (include "fulcio.fullname" .) .Values.server.serviceAccount.name }}
{{- else }}
{{- default "default" .Values.server.serviceAccount.name }}
{{- end }}
{{- end }}

{{/*
Create the image path for the passed in image field
*/}}
{{- define "fulcio.image" -}}
{{- $registryName := .registry -}}
{{- $repositoryName := .repository -}}
{{- $tag := .version -}}
{{- if .image -}}
  {{- $registryName = .image.registry -}}
  {{- $repositoryName = .image.repository -}}
  {{- $tag = .image.version -}}
{{- end -}}
{{- if .global -}}
  {{- if kindIs "map" .global.imageRegistry -}}
    {{- if hasKey .global.imageRegistry $registryName -}}
      {{- $registryName = index .global.imageRegistry $registryName -}}
    {{- end -}}
  {{- else if kindIs "string" .global.imageRegistry -}}
    {{- if .global.imageRegistry -}}
      {{- $registryName = .global.imageRegistry -}}
    {{- end -}}
  {{- end -}}
  {{- if kindIs "map" .global.imageRegistries -}}
    {{- if hasKey .global.imageRegistries $registryName -}}
      {{- $registryName = index .global.imageRegistries $registryName -}}
    {{- end -}}
  {{- end -}}
{{- end -}}
{{- if eq (substr 0 7 $tag) "sha256:" -}}
  {{- printf "%s/%s@%s" $registryName $repositoryName $tag -}}
{{- else -}}
  {{- printf "%s/%s:%s" $registryName $repositoryName $tag -}}
{{- end -}}
{{- end -}}

{{/*
Create Container Ports based on Service Ports
*/}}
{{- define "fulcio.containerPorts" -}}
{{- range . }}
- containerPort: {{ (ternary .port .targetPort (empty .targetPort)) | int }}
  protocol: {{ default "TCP" .protocol }}
{{- end -}}
{{- end -}}

{{/*
Create the name of the config
*/}}
{{- define "fulcio.config" -}}
{{ printf "%s-config" (include "fulcio.fullname" .) }}
{{- end }}

{{/*
Return the appropriate apiVersion for ingress.
*/}}
{{- define "fulcio.server.ingress.backend" -}}
{{- $root := index . 0 -}}
{{- $local := index . 1 -}}
{{- $servicePort := index . 2 -}}
service:
  name: {{ (default (include "fulcio.fullname" $root) $local.service_name) }}
  port:
    number: {{ $servicePort | int }}
{{- end -}}

{{/*
Return the contents for fulcio config.
*/}}
{{- define "fulcio.configmap.contents" -}}
{{- if .Values.config.contents -}}
{{- toPrettyJson .Values.config.contents }}
{{- else -}}
{
  "OIDCIssuers": {
    "https://kubernetes.default.svc": {
      "IssuerURL": "https://kubernetes.default.svc",
      "ClientID": "sigstore",
      "Type": "kubernetes"
    }
  },
  "MetaIssuers": {
    "https://kubernetes.*.svc": {
      "ClientID": "sigstore",
      "Type": "kubernetes"
    }
  }
}
{{- end -}}
{{- end -}}

{{/*
Return the contents for fulcio config yaml format.
*/}}
{{- define "fulcio.configmap.yaml" -}}
{{- if .Values.config.contents -}}
{{- toYaml .Values.config.contents }}
{{- else -}}
oidc-issuers:
  https://kubernetes.default.svc:
    issuer-url: https://kubernetes.default.svc
    client-id: sigstore
    type: kubernetes
meta-issuers:
  https://kubernetes.*.svc:
    client-id: sigstore
    type: kubernetes
{{- end -}}
{{- end -}}

{{/*
Return the CT log URL
*/}}
{{- define "fulcio.ctlog.url" -}}
{{- if .Values.server.args.disable_ct_log -}}
{{- else if .Values.server.args.ct_log_url -}}
{{ printf .Values.server.args.ct_log_url }}
{{- else -}}
http://{{ .Values.ctlog.name }}.{{ .Values.ctlog.namespace.name }}.svc/{{ .Values.ctlog.createctconfig.logPrefix }}
{{- end -}}
{{- end -}}
