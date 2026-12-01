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
  `fleet-cluster-inventory` namespace.
- **ClusterProfile sync labels go on the GKE cluster.** This README used to
  set `fleet-clusterinventory-management-cluster=true` on the hub's fleet
  membership. The current docs use GKE cluster labels, and all the
  ClusterProfile sync labels for the hub must be on the same resource, or the
  namespace label is ignored.
- **Argo CD v3.5 or later is required** by the Cluster Profile controller.
- **The `ClusterProfile` CRD must include `status.accessProviders`.** If the
  hub cluster ever ran the archived
  [Membership to ClusterProfile syncer](../fleet-clusterprofile-syncer/README.md),
  it has an older CRD. Follow that README's migration steps first.

Then migrate:

1. Uninstall the Argo CD ClusterProfile Syncer. If you installed it with Helm,
   uninstall the release, for example with
   `helm uninstall argocd-clusterprofile-syncer -n argocd`. If you used
   `install.yaml`, delete the resources it created, which are all named
   `argocd-clusterprofile-sync` or start with `argocd-clusterprofile-sync-`.
   Uninstalling it doesn't delete the cluster secrets it created, so Argo CD
   keeps deploying to your clusters in the meantime.
2. Add the access provider label to every cluster in the fleet, including the
   hub. Do this before you change the namespace in the next step, so that the
   new `ClusterProfile` resources get the right access provider:

   ```bash
   gcloud container clusters update CLUSTER_NAME --location=LOCATION \
     --update-labels=fleet-clusterinventory-access-provider-name=argo-cd-builtin-gcp
   ```

3. Set the ClusterProfile sync labels on the hub's GKE cluster, and remove the
   old label from its fleet membership if you set it there:

   ```bash
   gcloud container clusters update HUB_CLUSTER_NAME --location=LOCATION \
     --update-labels=fleet-clusterinventory-management-cluster=true,fleet-clusterinventory-namespace=argocd
   gcloud container fleet memberships update HUB_MEMBERSHIP_NAME --location=LOCATION \
     --remove-labels=fleet-clusterinventory-management-cluster
   ```

4. Install the Cluster Profile controller by following the
   [GCP quickstart](https://github.com/argoproj-labs/clusterprofile-integration-for-argocd/blob/main/docs/cluster-profiles-gcp-example.md).
5. Delete the cluster secrets the old syncer created. Do this soon after the
   new secrets appear: until then, Argo CD sees two cluster secrets that
   likely point to the same server URL, and it doesn't handle duplicate
   server URLs reliably. The old secrets are in the `argocd` namespace, are
   named `<namespace>.<name>`, and carry the
   `multicluster.x-k8s.io/managed-by-cp-syncer: "true"` annotation. Because
   that is an annotation and not a label, `kubectl delete -l` won't find
   them. This command deletes them:

   ```bash
   kubectl get secrets -n argocd -o json \
     | jq -r '.items[] | select(.metadata.annotations["multicluster.x-k8s.io/managed-by-cp-syncer"] == "true") | .metadata.name' \
     | xargs -r kubectl delete secret -n argocd
   ```

6. Delete the `ClusterProfile` resources left behind in the old namespace.
   ClusterProfile sync doesn't remove them when you change the namespace. If
   nothing else uses the `fleet-cluster-inventory` namespace, delete it:

   ```bash
   kubectl delete namespace fleet-cluster-inventory
   ```

7. Check that Argo CD lists your clusters under their new names, and that
   your applications sync.

The last version of the source code is available in the Git history of this
repository.
