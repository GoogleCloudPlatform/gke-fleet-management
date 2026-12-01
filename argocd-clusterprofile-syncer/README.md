# Argo CD ClusterProfile Syncer (archived)

> [!IMPORTANT]
> The Argo CD ClusterProfile Syncer has been archived and is no longer
> maintained. Its source code and Helm chart have been removed from this
> repository. Don't deploy it in new environments, and migrate existing
> installations to the supported projects below.

To sync your fleet's clusters into Argo CD, use these two projects together:

1. The [Fleet ClusterProfile Syncer](https://cloud.google.com/kubernetes-engine/fleet-management/docs/generate-inventory-for-integrations)
   runs in Google Cloud. It creates and updates a `ClusterProfile` resource in
   your hub cluster for every cluster in your fleet.
2. The [Cluster Profile controller for Argo CD](https://github.com/argoproj-labs/clusterprofile-integration-for-argocd)
   turns those `ClusterProfile` resources into Argo CD cluster secrets.

The [GCP quickstart](https://github.com/argoproj-labs/clusterprofile-integration-for-argocd/blob/main/docs/cluster-profiles-gcp-example.md)
walks through the setup end to end.

## Migrating an existing installation

Plan for these differences before you switch:

- **Cluster names change.** Argo CD takes a cluster's name from its secret.
  The old syncer named each cluster `<namespace>.<name>`, for example
  `fleet-cluster-inventory.cluster-1-us-west1`. The Cluster Profile
  controller uses only the `ClusterProfile` name, for example
  `cluster-1-us-west1`. Update any `Application` that sets
  `destination.name`, and any `ApplicationSet` template that uses the
  cluster `name`.
- **ClusterProfiles must be in the Argo CD namespace.** The Cluster Profile
  controller creates each secret in the same namespace as its
  `ClusterProfile`, and Argo CD reads cluster secrets only from its own
  namespace. The old syncer read `ClusterProfile` resources from every
  namespace, so you might still be using the default
  `fleet-cluster-inventory` namespace. Add the
  `fleet-clusterinventory-namespace=argocd` label to your hub cluster so
  that ClusterProfile sync writes to the `argocd` namespace.
- **Argo CD v3.5 or later is required** by the Cluster Profile controller.

Then migrate:

1. Uninstall the Argo CD ClusterProfile Syncer. If you installed it with Helm,
   uninstall the release, for example with
   `helm uninstall argocd-clusterprofile-syncer -n argocd`. If you used
   `install.yaml`, delete the resources it created, which are all named
   `argocd-clusterprofile-sync` or start with `argocd-clusterprofile-sync-`.
   Uninstalling it doesn't delete the cluster secrets it created, so Argo CD
   keeps deploying to your clusters in the meantime.
2. Set up ClusterProfile sync and install the Cluster Profile controller by
   following the
   [GCP quickstart](https://github.com/argoproj-labs/clusterprofile-integration-for-argocd/blob/main/docs/cluster-profiles-gcp-example.md).
3. Delete the cluster secrets the old syncer created. They carry the
   annotation `multicluster.x-k8s.io/managed-by-cp-syncer: "true"`. Do this
   soon after the new secrets appear: until then, Argo CD sees two cluster
   secrets that likely point to the same server URL, and it doesn't handle
   duplicate server URLs reliably.
4. Check that Argo CD lists your clusters under their new names, and that
   your applications sync.

The last version of the source code is available in the Git history of this
repository.
