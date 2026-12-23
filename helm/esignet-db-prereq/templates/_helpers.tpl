{{/*
Return the settings of the selected DB system as YAML, or fail if it is not supported
*/}}
{{- define "esignet-db-prereq.database" -}}
{{- $type := required "dbType is required" .Values.dbType -}}
{{- if not (hasKey .Values.databases $type) -}}
{{- fail (printf "dbType %q has no entry under databases" $type) -}}
{{- end -}}
{{- if not (.Files.Get (printf "scripts/%s/driver.sh" $type)) -}}
{{- fail (printf "dbType %q has no scripts/%s/driver.sh in the chart" $type $type) -}}
{{- end -}}
{{- toYaml (get .Values.databases $type) -}}
{{- end -}}
