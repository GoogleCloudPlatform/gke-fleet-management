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
