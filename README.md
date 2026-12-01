# gke-fleet-management

This repository contains tools, code samples, and other resources to help you leverage [Fleet](https://cloud.google.com/kubernetes-engine/fleet-management/docs) for managing your clusters.

## Repository Structure

<!-- markdownlint-disable MD033 -->
<table>

  <tr>
    <th style="text-align: center;">Folder</th>
    <th style="text-align: center;">Description</th>
  </tr>
  <tr>
    <td>fleet-argocd-plugin</td>
    <td>
        Example code to build and deploy an <a href="https://argo-cd.readthedocs.io/en/latest/operator-manual/applicationset/Generators-Plugin/"><code>ArgoCD plugin generator</code></a> for managing multiple clusters.
    </td>
  </tr>
  <tr>
    <td>fleet-charts</td>
    <td>
        Sample <a href="https://helm.sh/">Helm</a> Charts for use with <a href="https://cloud.google.com/kubernetes-engine/fleet-management/docs">fleets</a>.
        See the <a href="fleet-charts/README.md">fleet-charts README</a> for the list of charts, including how to set up Managed Service for Prometheus on non-GKE clusters.
    </td>
  </tr>
  <tr>
    <td>multi-cluster-orchestrator</td>
    <td>
        Simplifies multi-cluster deployments, optimizes resource utilization, and enhances workload reliability and performance.
    </td>
  </tr>
  <tr>
    <td>gcp-auth-plugin</td>
    <td>
        Plugin to generate cluster credentials. It can be used as a credentials plugin in the ClusterProfile API.
    </td>
  </tr>
</table>
<!-- markdownlint-enable MD033 -->

### Archived

The [`argocd-clusterprofile-syncer`](./argocd-clusterprofile-syncer/README.md)
and [`fleet-clusterprofile-syncer`](./fleet-clusterprofile-syncer/README.md)
folders have been archived. Use the
[Fleet ClusterProfile Syncer](https://cloud.google.com/kubernetes-engine/fleet-management/docs/generate-inventory-for-integrations)
and the
[Cluster Profile controller for Argo CD](https://github.com/argoproj-labs/clusterprofile-integration-for-argocd)
instead. Each folder's README has migration steps.

## Get help

Please use the [Issues page](https://github.com/GoogleCloudPlatform/gke-fleet-management/issues) to provide feedback or submit a bug report.

## Disclaimer

This is not an officially supported Google product. The code in this repository is for demonstrative purposes only.


## References
- [Fleet Management Overview](https://cloud.google.com/kubernetes-engine/fleet-management/docs)
- [Fleet Concepts](https://cloud.google.com/kubernetes-engine/fleet-management/docs/fleet-concepts)
