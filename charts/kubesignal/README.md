# KubeSignal

KubeSignal runs Kubernetes SRE and capacity audits on demand or on an hourly schedule.
It writes Markdown and JSON reports to a private object bucket. An independent archive
probe can expose report-publication metrics to Prometheus.

## Install

Provide an image you can pull from the target cluster, its SHA-256 digest, and an
existing report bucket. Copy one of the render-only values examples and replace its
placeholder values.

- [GCS values](examples/gcs.yaml) configure a Google Cloud Storage bucket.
- [MinIO values](examples/minio.yaml) configure an S3-compatible endpoint.

Once chart version 0.1.0 is released, install it with:

```sh
helm repo add dawidmalina https://dawidmalina.github.io/helm-charts
helm repo update dawidmalina
helm upgrade --install kubesignal dawidmalina/kubesignal \
  --namespace kubesignal --create-namespace --version 0.1.0 -f my-values.yaml
```

The chart is disabled by default. Set `enabled: true` to create the workloads and
their supporting resources. The CronJob stays suspended until `schedule.suspend`
is set to `false`. Set `manual.enabled: true` and a unique `manual.name` to render
an ad hoc Job. The chart requires Kubernetes 1.27 or newer for UTC schedules.

## Storage and telemetry

| Value | Purpose |
| --- | --- |
| `config.storage` | Select `gcs` or `s3` and set the bucket, prefix, and S3 endpoint and region when applicable. |
| `auditServiceAccountAnnotations`, `probeServiceAccountAnnotations` | Attach configured Workload Identity Federation identities for GCS. Grant the auditor object creation and the probe bucket listing separately. |
| `auditSecret`, `probeSecret` | Reference existing Secrets for the corresponding workload. S3 credentials use `AWS_ACCESS_KEY_ID` and `AWS_SECRET_ACCESS_KEY`. |
| `caConfigMap` | Reference a ConfigMap with `ca.crt` for the S3 client's private certificate authority. |
| `config.prometheus`, `config.loki` | Set the telemetry endpoints and their selectors. Kubernetes inventory is collected using the audit ServiceAccount. |
| `config.llm` | Set the Chat Completions base URL, model, and optional bearer-token environment variable name. Put the token in the existing audit Secret. Log-excerpt export is disabled by default. |
| `monitor.enabled` | Enable the independent archive probe. Its Service exposes `/metrics` on port 9108. |
| `monitor.prometheusRule` | Create the ServiceMonitor and PrometheusRule when the Prometheus Operator CRDs are present. Set the discovery labels for your installation. |

The audit ServiceAccount can list only the Kubernetes resource types used by the
audit and read Job metadata in its own namespace. Configure private bucket lifecycle
and operator read access through the storage provider.

## Changelog

- `0.1.0` — Add suspended hourly audits, manual Jobs, GCS and S3-compatible storage, and the archive probe.
