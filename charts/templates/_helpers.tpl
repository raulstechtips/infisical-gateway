{{/* Common labels for wrapper-owned objects. */}}
{{- define "infisical-gateway-wrapper.labels" -}}
app.kubernetes.io/name: {{ .Chart.Name }}
app.kubernetes.io/instance: {{ .Release.Name }}
app.kubernetes.io/managed-by: {{ .Release.Service }}
helm.sh/chart: {{ printf "%s-%s" .Chart.Name .Chart.Version | replace "+" "_" | trunc 63 | trimSuffix "-" }}
{{- end -}}

{{/* Active profile: global.activeProfile wins over activeProfile. */}}
{{- define "infisical-gateway-wrapper.activeProfile" -}}
{{- dig "activeProfile" "" (.Values.global | default dict) | default .Values.activeProfile -}}
{{- end -}}

{{/* Labels of the upstream gateway pods of this release (same as the upstream selector). */}}
{{- define "infisical-gateway-wrapper.podSelectorLabels" -}}
app.kubernetes.io/name: {{ default "infisical-gateway" (index .Values "infisical-gateway").nameOverride | trunc 63 | trimSuffix "-" }}
app.kubernetes.io/instance: {{ .Release.Name }}
{{- end -}}
