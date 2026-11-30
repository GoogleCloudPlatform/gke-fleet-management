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

1. Install the Cluster Profile controller for Argo CD by following the
   [GCP quickstart](https://github.com/argoproj-labs/clusterprofile-integration-for-argocd/blob/main/docs/cluster-profiles-gcp-example.md).
   The controller requires Argo CD v3.5 or later.
2. Check that Argo CD lists your clusters through the new secrets. The
   controller names them `cluster-<ClusterProfile name>` and creates them in
   the same namespace as the `ClusterProfile`. The old syncer named them
   `<namespace>.<name>` in the `argocd` namespace, so update any
   `Application` or `ApplicationSet` that refers to a cluster by name.
3. Uninstall the Argo CD ClusterProfile Syncer. If you installed it with Helm,
   uninstall the release, for example with
   `helm uninstall argocd-clusterprofile-syncer -n argocd`. If you used
   `install.yaml`, delete the resources it created, which are all named
   `argocd-clusterprofile-sync` or start with `argocd-clusterprofile-sync-`.
4. Delete the cluster secrets the old syncer left behind. They carry the
   annotation `multicluster.x-k8s.io/managed-by-cp-syncer: "true"`.

The last version of the source code is available in the Git history of this
repository.
