# Membership to ClusterProfile syncer (archived)

> [!IMPORTANT]
> This experimental, bash-based syncer has been archived and is no longer
> maintained. Its scripts and manifests have been removed from this
> repository. Don't deploy it in new environments, and migrate existing
> installations to the supported service below.

Use the [Fleet ClusterProfile Syncer](https://cloud.google.com/kubernetes-engine/fleet-management/docs/generate-inventory-for-integrations)
instead. It runs in Google Cloud and keeps a `ClusterProfile` resource in your
hub cluster for every cluster in your fleet, with nothing to install or run
yourself.

To use the generated `ClusterProfile` resources with Argo CD, install the
[Cluster Profile controller for Argo CD](https://github.com/argoproj-labs/clusterprofile-integration-for-argocd)
and follow its
[GCP quickstart](https://github.com/argoproj-labs/clusterprofile-integration-for-argocd/blob/main/docs/cluster-profiles-gcp-example.md).

## Migrating an existing installation

1. Enable ClusterProfile sync on your hub cluster by following
   [Generate inventory for third-party integrations](https://cloud.google.com/kubernetes-engine/fleet-management/docs/generate-inventory-for-integrations).
2. Delete the old syncer and the `ClusterProfile` resources it created. It
   wrote them to a namespace named after your project ID:

   ```bash
   kubectl delete namespace $(gcloud config get-value project)
   ```

3. Delete the `clusterprofileadmin` ClusterRole that the old install applied.
   It is aggregated into the built-in `admin` role, so it lets every namespace
   admin create and edit `ClusterProfile` resources:

   ```bash
   kubectl delete clusterrole clusterprofileadmin
   ```

4. Remove the `roles/gkehub.viewer` and `roles/gkehub.gatewayReader` IAM
   bindings that the old install granted to the `clusterprofile-syncer`
   Kubernetes service account.

The last version of the scripts is available in the Git history of this
repository.
