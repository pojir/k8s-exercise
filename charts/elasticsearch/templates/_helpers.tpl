{{- define "elasticsearch-poc.name" -}}
{{- default .Chart.Name .Values.elasticsearch.nameOverride | trunc 63 | trimSuffix "-" -}}
{{- end -}}

{{- define "elasticsearch-poc.fullname" -}}
{{- if .Values.elasticsearch.nameOverride -}}
{{- .Values.elasticsearch.nameOverride | trunc 63 | trimSuffix "-" -}}
{{- else -}}
{{- printf "%s-%s" .Release.Name .Chart.Name | trunc 63 | trimSuffix "-" -}}
{{- end -}}
{{- end -}}

{{- define "elasticsearch-poc.labels" -}}
app.kubernetes.io/name: {{ include "elasticsearch-poc.name" . }}
app.kubernetes.io/instance: {{ .Release.Name }}
app.kubernetes.io/managed-by: {{ .Release.Service }}
helm.sh/chart: {{ printf "%s-%s" .Chart.Name .Chart.Version | replace "+" "_" }}
{{- end -}}

{{- define "elasticsearch-poc.storageClassName" -}}
{{- default (printf "%s-storage" (include "elasticsearch-poc.fullname" .)) .Values.storageClass.name | trunc 63 | trimSuffix "-" -}}
{{- end -}}

{{- define "elasticsearch-poc.elasticsearchStorageClassName" -}}
{{- if .Values.elasticsearch.storage.storageClassName -}}
{{- .Values.elasticsearch.storage.storageClassName -}}
{{- else if .Values.storageClass.enabled -}}
{{- include "elasticsearch-poc.storageClassName" . -}}
{{- end -}}
{{- end -}}

{{- define "elasticsearch-poc.certificateSecretName" -}}
{{- default (printf "%s-http-tls" (include "elasticsearch-poc.fullname" .)) .Values.certificate.secretName | trunc 63 | trimSuffix "-" -}}
{{- end -}}

{{- define "elasticsearch-poc.certificateIssuerName" -}}
{{- default (printf "%s-letsencrypt" (include "elasticsearch-poc.fullname" .)) .Values.certificate.issuer.name | trunc 63 | trimSuffix "-" -}}
{{- end -}}
