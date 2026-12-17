{{/*
Copyright 2026 Google LLC

Licensed under the Apache License, Version 2.0 (the "License");
you may not use this file except in compliance with the License.
You may obtain a copy of the License at

     http://www.apache.org/licenses/LICENSE-2.0

Unless required by applicable law or agreed to in writing, software
distributed under the License is distributed on an "AS IS" BASIS,
WITHOUT WARRANTIES OR CONDITIONS OF ANY KIND, either express or implied.
See the License for the specific language governing permissions and
limitations under the License.
*/}}

{{/*
Validate a Go time.Duration string (defense-in-depth alongside values.schema.json when
--skip-schema-validation is used, preventing unitless nanosecond decoding and YAML injection).
Expects a dict with keys: name, value, allowZero, allowEmpty.
*/}}
{{- define "system-metrics.validateDuration" -}}
{{- $val := .value -}}
{{- if not (empty $val) -}}
  {{- $pattern := ternary "\\A(0|([0-9]+(\\.[0-9]+)?(ns|us|µs|μs|ms|s|m|h))+)\\z" "\\A([0-9]+(\\.[0-9]+)?(ns|us|µs|μs|ms|s|m|h))+\\z" .allowZero -}}
  {{- if not (regexMatch $pattern $val) -}}
    {{- fail (printf "%s (%q) must be a valid Go duration with units (for example, \"30s\" or \"1m30s\")" .name $val) -}}
  {{- end -}}
{{- else if not .allowEmpty -}}
  {{- fail (printf "%s must be a non-empty Go duration with units (for example, \"60s\")" .name) -}}
{{- end -}}
{{- end -}}

{{/*
Shared batch processor block for both DaemonSet and cluster-state collectors.
*/}}
{{- define "system-metrics.batchProcessor" -}}
{{- $batch := .Values.batch | default dict -}}
{{- $batchSize := int (ternary 200 $batch.sendBatchSize (kindIs "invalid" $batch.sendBatchSize)) -}}
{{- $batchMaxSize := int (ternary 500 $batch.sendBatchMaxSize (kindIs "invalid" $batch.sendBatchMaxSize)) -}}
{{- $batchTimeout := default "5s" (default "" $batch.timeout) -}}
{{- include "system-metrics.validateDuration" (dict "name" "batch.timeout" "value" $batchTimeout "allowZero" true "allowEmpty" false) -}}
{{- if and (gt $batchMaxSize 0) (lt $batchMaxSize $batchSize) -}}
{{- fail (printf "batch.sendBatchMaxSize (%d) must be 0 or >= batch.sendBatchSize (%d)" $batchMaxSize $batchSize) -}}
{{- end }}
  batch:
    send_batch_max_size: {{ $batchMaxSize }}
    send_batch_size: {{ $batchSize }}
    timeout: {{ $batchTimeout }}
{{- end -}}

{{/*
Shared googlemanagedprometheus exporter block for both DaemonSet and cluster-state collectors.
*/}}
{{- define "system-metrics.gmpExporter" -}}
{{- $exporter := .Values.exporter | default dict -}}
{{- $exporterTimeout := default "" $exporter.timeout -}}
{{- include "system-metrics.validateDuration" (dict "name" "exporter.timeout" "value" $exporterTimeout "allowZero" true "allowEmpty" true) -}}
{{- $exporterCompression := default "" $exporter.compression -}}
{{- $sq := $exporter.sendingQueue | default dict -}}
{{- $sqSizer := default "" $sq.sizer -}}
{{- $sqDisabled := and (not (kindIs "invalid" $sq.enabled)) (not $sq.enabled) -}}
{{- if and (not $sqDisabled) (or (eq $sqSizer "items") (eq $sqSizer "bytes")) (kindIs "invalid" $sq.queueSize) -}}
{{- fail (printf "exporter.sendingQueue.queueSize must be set when exporter.sendingQueue.sizer is %q (the collector default of 1000 is sized for requests)" $sqSizer) -}}
{{- end -}}
{{- $hasSq := or (not (kindIs "invalid" $sq.enabled)) (not (kindIs "invalid" $sq.numConsumers)) (not (kindIs "invalid" $sq.queueSize)) (not (empty $sqSizer)) (not (kindIs "invalid" $sq.blockOnOverflow)) }}
exporters:
  googlemanagedprometheus:
    project: {{ .Values.projectId | quote }}
    {{- if $exporterTimeout }}
    timeout: {{ $exporterTimeout }}
    {{- end }}
    {{- if $hasSq }}
    sending_queue:
      {{- if not (kindIs "invalid" $sq.enabled) }}
      enabled: {{ $sq.enabled }}
      {{- end }}
      {{- if not (kindIs "invalid" $sq.numConsumers) }}
      num_consumers: {{ int $sq.numConsumers }}
      {{- end }}
      {{- if not (kindIs "invalid" $sq.queueSize) }}
      queue_size: {{ int $sq.queueSize }}
      {{- end }}
      {{- if $sqSizer }}
      sizer: {{ $sqSizer }}
      {{- end }}
      {{- if not (kindIs "invalid" $sq.blockOnOverflow) }}
      block_on_overflow: {{ $sq.blockOnOverflow }}
      {{- end }}
    {{- end }}
    metric:
      {{- if $exporterCompression }}
      compression: {{ $exporterCompression }}
      {{- end }}
      extra_metrics_config:
        enable_target_info: false
        enable_scope_info: false
{{- end -}}
