{{- define "kubesignal.labels" -}}
helm.sh/chart: {{ regexReplaceAll "[_.-]+$" (printf "%s-%s" .Chart.Name .Chart.Version | replace "+" "_" | trunc 63) "" | quote }}
app.kubernetes.io/name: {{ .Chart.Name | quote }}
app.kubernetes.io/instance: {{ .Release.Name | quote }}
app.kubernetes.io/managed-by: {{ .Release.Service | quote }}
{{- end -}}
{{- define "kubesignal.probeSelector" -}}
app.kubernetes.io/instance: {{ .Release.Name | quote }}
app.kubernetes.io/component: archive-probe
{{- end -}}
{{- define "kubesignal.name" -}}
{{- .Release.Name | trunc 40 | trimSuffix "-" -}}
{{- end -}}
{{- define "kubesignal.image" -}}
{{- printf "%s@%s" (required "image.repository is required when enabled" .Values.image.repository) (required "image.digest is required when enabled" .Values.image.digest) -}}
{{- end -}}
{{- define "kubesignal.security" -}}
allowPrivilegeEscalation: false
readOnlyRootFilesystem: true
capabilities:
  drop: ["ALL"]
{{- end -}}
{{- define "kubesignal.podSecurity" -}}
runAsNonRoot: true
runAsUser: 10001
runAsGroup: 10001
seccompProfile:
  type: RuntimeDefault
{{- end -}}
{{- define "kubesignal.mounts" -}}
- name: config
  mountPath: /etc/kubesignal
  readOnly: true
{{- if .Values.caConfigMap }}
- name: ca
  mountPath: /etc/kubesignal-ca
  readOnly: true
{{- end }}
{{- end -}}
{{- define "kubesignal.volumes" -}}
- name: config
  configMap:
    name: {{ include "kubesignal.name" . }}
{{- if .Values.caConfigMap }}
- name: ca
  configMap:
    name: {{ .Values.caConfigMap | quote }}
{{- end }}
{{- end -}}
{{- define "kubesignal.auditSpec" -}}
activeDeadlineSeconds: 300
backoffLimit: 1
ttlSecondsAfterFinished: 86400
template:
  metadata:
    labels:
      {{- include "kubesignal.labels" .root | nindent 6 }}
  spec:
    restartPolicy: Never
    serviceAccountName: {{ include "kubesignal.name" .root }}
    securityContext:
      {{- include "kubesignal.podSecurity" .root | nindent 6 }}
    {{- with .root.Values.pullSecrets }}
    imagePullSecrets:
      {{- toYaml . | nindent 6 }}
    {{- end }}
    containers:
      - name: audit
        image: {{ include "kubesignal.image" .root | quote }}
        imagePullPolicy: {{ .root.Values.image.pullPolicy }}
        args: {{ .args | toJson }}
        resources:
          requests:
            cpu: 100m
            memory: 128Mi
          limits:
            memory: 512Mi
        securityContext:
          {{- include "kubesignal.security" .root | nindent 10 }}
        {{- with .root.Values.auditSecret }}
        envFrom:
          - secretRef:
              name: {{ . | quote }}
        {{- end }}
        env:
          - name: POD_NAMESPACE
            valueFrom:
              fieldRef:
                fieldPath: metadata.namespace
          - name: POD_UID
            valueFrom:
              fieldRef:
                fieldPath: metadata.uid
          - name: JOB_NAME
            valueFrom:
              fieldRef:
                fieldPath: metadata.labels['batch.kubernetes.io/job-name']
          {{- if .root.Values.caConfigMap }}
          - name: AWS_CA_BUNDLE
            value: /etc/kubesignal-ca/ca.crt
          {{- end }}
        volumeMounts:
          {{- include "kubesignal.mounts" .root | nindent 10 }}
    volumes:
      {{- include "kubesignal.volumes" .root | nindent 6 }}
{{- end -}}
