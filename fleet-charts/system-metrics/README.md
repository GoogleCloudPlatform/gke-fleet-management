# System Metrics OpenTelemetry Collector Helm Chart

This Helm chart deploys the Google-Built OpenTelemetry Collector (`otelcol-google`) in `kube-system` to collect host system metrics and Kubelet node/pod/container/volume metrics (`DaemonSet`) and cluster-level object state metrics (single-replica `Deployment`), and export them to Google Cloud Managed Service for Prometheus (GMP) using Fleet Workload Identity Federation (WIF).

## Features

- **Keyless Authentication (Fleet WIF)**: Authenticates to Google Cloud Monitoring / Managed Service for Prometheus using a projected Kubernetes Service Account token (`<PROJECT_ID>.svc.id.goog`) and an `external_account` Application Default Credentials configuration—no service account keys required.
- **Optional Service Account Impersonation**: Supports impersonating a Google Cloud Service Account (`serviceAccountEmail`) when required by VPC Service Controls (VPC-SC).
- **Read-Only Kubernetes RBAC**: Grants only `get`, `list`, and `watch` permissions on `pods`, `namespaces`, `nodes`, `nodes/stats`, `nodes/proxy`, and `replicasets` for local Kubelet metric scraping and Kubernetes metadata enrichment. When cluster state is enabled, also `services`, `resourcequotas`, `replicationcontrollers`, `deployments`, `daemonsets`, `statefulsets`, `jobs`, `cronjobs`, and `horizontalpodautoscalers`.
- **Metric Collection**:
  - Host metrics (`cpu`, `memory`, `load`, `paging`, `disk`, `filesystem`, `processes`) via the `hostmetrics` receiver reading `/hostfs`.
  - Kubelet metrics (`node`, `pod`, `container`, `volume`) via the `kubeletstats` receiver scraping the local node Kubelet endpoint (`https://${env:NODE_IP}:10250`, or `https://[${env:NODE_IP}]:10250` when `ipFamily` is `"IPv6"`).
  - Cluster-level object state via the `k8s_cluster` receiver in a single-replica `Deployment` (`clusterState.enabled`): namespaces, nodes (conditions and allocatable resources), pods and containers (phase, restarts, readiness, requests, and limits), deployments, replicasets, statefulsets, daemonsets, jobs, cronjobs, HPAs, replication controllers, and resource quotas. It reuses the collector's ServiceAccount, so no extra IAM binding is needed. See [Cluster-State Metrics](#cluster-state-metrics).

## Prerequisites

1. Register the cluster with a Fleet membership that has Workload Identity enabled:

   ```bash
   gcloud container fleet memberships create <MEMBERSHIP_NAME> \
     --project=<PROJECT_ID> \
     --location=<LOCATION> \
     --enable-workload-identity \
     --has-private-issuer \
     --membership-type=READONLY
   ```

2. Grant `roles/monitoring.metricWriter` to the Fleet Workload Identity principal (or to the impersonated Google Service Account if using `serviceAccountEmail`). Replace `<NAMESPACE>` with the chart's `namespace` value (default: `kube-system`):

   ```bash
   gcloud projects add-iam-policy-binding <PROJECT_ID> \
     --member="principal://iam.googleapis.com/projects/<PROJECT_NUMBER>/locations/global/workloadIdentityPools/<PROJECT_ID>.svc.id.goog/subject/ns/<NAMESPACE>/sa/system-metrics-otel-collector" \
     --role="roles/monitoring.metricWriter"
   ```

## Installation

Install the chart with your Fleet project and membership details:

```bash
helm install system-metrics ./fleet-charts/system-metrics \
  --set projectId=<PROJECT_ID> \
  --set membershipName=<MEMBERSHIP_NAME> \
  --set location=<GCP_REGION_OR_ZONE>
```

On GKE clusters with Workload Identity enabled (`gke-metadata-server`), add `--set useProjectedKsaToken=false` to authenticate through the GKE metadata server instead of the projected token and credential file.

On IPv6-only or IPv6-first dual-stack clusters, add `--set ipFamily=IPv6` so the `kubeletstats` endpoint brackets the IPv6 node IP (`https://[${env:NODE_IP}]:10250`). If you leave `ipFamily` set to `"IPv4"` on an IPv6 node, `kubeletstats` scrapes fail on the unbracketed URL while `health_check` and `hostmetrics` keep the Pod `Ready`; check the collector logs for URL parse or dial errors if `k8s_node_*` metrics are missing.

On IPv6-only clusters, `useProjectedKsaToken=true` requires IPv6 or NAT64 egress to `sts.googleapis.com` and the Cloud Monitoring API, and `useProjectedKsaToken=false` requires a reachable GKE metadata server.

## Configuration Values

- `projectId` (required): GCP Fleet Project ID.
- `membershipName` (required): Fleet membership name.
- `location` (required): Cloud Monitoring location — must be a GCP region or zone (e.g., `"us-central1"`). `"global"` is not allowed by the `prometheus_target` Monitored Resource.
- `membershipLocation` (default: `"global"`): Fleet membership location (e.g., `"global"`, `"us-central1"`).
- `clusterName` (default: `""`): Cluster name label in Cloud Monitoring (defaults to `membershipName` when empty).
- `namespace` (default: `"kube-system"`): Kubernetes namespace for the collector resources.
- `serviceAccountEmail` (default: `""`): Optional Google Cloud Service Account email for Fleet WIF impersonation.
- `useProjectedKsaToken` (default: `true`): When `true`, authenticates with a projected KSA token and an `external_account` credential `Secret` (required for clusters without the GKE metadata server and for VPC-SC impersonation). When `false`, relies on the GKE metadata server and, if `serviceAccountEmail` is set, annotates the `ServiceAccount` with `iam.gke.io/gcp-service-account`.
- `ipFamily` (default: `"IPv4"`): Primary IP family of the cluster's nodes (`"IPv4"` or `"IPv6"`). Set to `"IPv6"` on IPv6-only or IPv6-first dual-stack clusters where the `status.hostIP` field is an IPv6 address.
- `collectionInterval` (default: `"60s"`): Scrape interval for `hostmetrics`, `kubeletstats`, and `k8s_cluster` receivers.
- `hostmetrics.enabled` (default: `true`): Enable the `hostmetrics` receiver (and the `/hostfs` mount on the `DaemonSet`). At least one of `hostmetrics.enabled` or `kubeletstats.enabled` must be `true`.
- `hostmetrics.scrapers` (default: all `true` for `cpu`, `memory`, `load`, `paging`, `disk`, `filesystem`, and `processes`): Per-scraper booleans for `hostmetrics`. On high-core-count nodes, disabling `cpu` (or setting `hostmetrics.aggregateCpu=true`) avoids emitting 8 series per logical CPU.
- `hostmetrics.aggregateCpu` (default: `false`): When `true` (and `hostmetrics.scrapers.cpu` is `true`), aggregates `system.cpu.time` across logical CPUs by `state` inside `transform/collision`, reducing per-node CPU time series from `N_cpu * 8` to 8 while preserving Linux CPU states (`user`, `system`, `wait`, `steal`, and so on).
- `hostmetrics.disk.extraExcludeDevices` (default: `[]`): Additional regexp patterns appended to the built-in block device exclusions (`^loop.*$`, `^ram.*$`).
- `hostmetrics.filesystem.extraExcludeFsTypes` / `hostmetrics.filesystem.extraExcludeMountPoints` (default: `[]`): Additional filesystem types and mount point regexp patterns appended to the built-in virtual filesystem and container mount exclusions.
- `kubeletstats.enabled` (default: `true`): Enable the `kubeletstats` receiver and the `DaemonSet` `ClusterRole` and `ClusterRoleBinding`.
- `kubeletstats.metricGroups` (default: `[node, pod, container, volume]`): Non-empty subset of kubelet metric groups to collect (for example, `[node, pod]` to reduce container and volume series cardinality; `[node]` also omits the `k8sattributes` processor).
- `image.repository` (default: `"us-docker.pkg.dev/cloud-ops-agents-artifacts/google-cloud-opentelemetry-collector/otelcol-google"`): Collector image repository.
- `image.tag` (default: `"0.156.1"`): Collector image tag.
- `resources`: CPU and memory requests/limits for the `DaemonSet` collector container. Keep `limits.memory` set: the collector's `memory_limiter` uses 80% of the container's memory limit, or of the node's memory if there's no limit.
- `tolerations` (default: `[{operator: "Exists"}]`): Pod tolerations for the `DaemonSet`.
- `clusterState.enabled` (default: `true`): Collect cluster-level object state metrics.
- `clusterState.collectionInterval` (default: `""`): Optional scrape interval override for the `k8s_cluster` receiver (defaults to `collectionInterval` when empty).
- `clusterState.resources`: CPU and memory requests/limits for the cluster-state collector. The receiver caches the watched objects in memory, so raise the memory limit on large clusters. Keep `limits.memory` set, for the same reason as `resources`.
- `clusterState.nodeSelector` (default: `{}`): Node selector for the cluster-state `Deployment`.
- `clusterState.tolerations` (default: `[]`): Pod tolerations for the cluster-state `Deployment`. Set these if every node in the cluster is tainted.


## Cluster-State Metrics

Cluster-state metrics are exported with `job="k8s-cluster-state"` and `instance` set to the cluster name. (The collector pod's own kubelet metrics use `job="system-metrics-cluster-state"`, its Deployment name.) Each object's namespace is the `namespace` target label, and its identity is carried in these metric labels:

- `node`, `pod`, `container`
- `deployment`, `replicaset`, `statefulset`, `daemonset`, `replicationcontroller`
- `k8s_job` (Job name; `job` is reserved for the target label), `cronjob`
- `hpa`, `resourcequota` (plus `resource` for the quota's resource type)

Metric names follow OpenTelemetry semantic conventions (for example `k8s_deployment_available`, `k8s_pod_phase`, `k8s_node_condition_ready`), not kube-state-metrics names.

> [!NOTE]
> - Both workloads set a `checksum/config` pod template annotation computed from their rendered collector
>   `ConfigMap` and Workload Identity settings, so `helm upgrade` rolls pods automatically on config or
>   credential changes. If you modify rendered manifests by using `helm --post-renderer`, update
>   `checksum/config` or run `kubectl rollout restart` manually, because post-renderers run after Helm
>   template evaluation.
> - When upgrading from `0.3.0` to `0.4.0`, pass `helm upgrade --reset-then-reuse-values` (Helm 3.14+) or
>   supply your values file with `-f` instead of `--reuse-values`, because `values.schema.json` requires the
>   new `hostmetrics` and `kubeletstats` keys.
> - All cluster-state metrics are gauges, including `k8s_container_restarts` (unlike kube-state-metrics' counter),
>   so use gauge functions such as `changes()` rather than `rate()` or `increase()`.
> - The cluster-state collector runs as a single replica, so if its node fails, these metrics stop until the pod
>   is rescheduled (about 5 minutes with the default Kubernetes not-ready tolerations).
> - The cluster-state RBAC is bound to the collector's shared ServiceAccount, so the `DaemonSet` pods can also
>   read the objects listed above.
