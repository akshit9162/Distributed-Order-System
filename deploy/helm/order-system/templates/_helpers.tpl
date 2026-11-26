{{- define "os.labels" -}}
app.kubernetes.io/part-of: order-system
app.kubernetes.io/managed-by: {{ .Release.Service }}
{{- end -}}

{{/* JDBC URL for "postgres/orderdb" or "mysql/paymentdb". */}}
{{- define "os.jdbc" -}}
{{- $parts := splitList "/" . -}}
{{- if eq (first $parts) "mysql" -}}
jdbc:mysql://mysql:3306/{{ last $parts }}
{{- else -}}
jdbc:postgresql://postgres:5432/{{ last $parts }}
{{- end -}}
{{- end -}}
