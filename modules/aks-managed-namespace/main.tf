locals {
  # Marked as Terraform-managed, like every resource from these modules.
  tags = merge(var.tags, { managed_by = "terraform" })
}

# An AKS MANAGED NAMESPACE: a Kubernetes namespace that Azure creates and
# manages as a normal Azure resource. Two reasons to use one instead of a
# namespace created with kubectl:
#
#   1. The infrastructure pipeline creates it with Terraform, so the app pipeline
#      never needs cluster-admin rights just to make its namespace.
#   2. Azure roles can be granted on THIS namespace only (scope = this resource's
#      ID), e.g. "AKS Namespace User" + "AKS RBAC Writer" let a deploy pipeline
#      sign in and deploy here and nowhere else in the cluster.
#
# Azure also creates a ResourceQuota (CPU/memory caps) and a NetworkPolicy
# inside the namespace from the settings below.
resource "azapi_resource" "this" {
  type      = "Microsoft.ContainerService/managedClusters/managedNamespaces@2026-09-01"
  name      = var.name
  parent_id = var.cluster_id
  location  = var.location
  tags      = local.tags

  body = {
    properties = {
      labels      = var.labels
      annotations = var.annotations

      # Caps for the WHOLE namespace (sum of all its pods). Pods must declare
      # requests and limits for any resource that has a cap here.
      defaultResourceQuota = {
        cpuRequest    = var.resource_quota.cpu_request
        cpuLimit      = var.resource_quota.cpu_limit
        memoryRequest = var.resource_quota.memory_request
        memoryLimit   = var.resource_quota.memory_limit
      }

      defaultNetworkPolicy = {
        ingress = var.ingress_policy
        egress  = var.egress_policy
      }

      # Never: fail instead of taking over a namespace someone made by hand.
      adoptionPolicy = var.adoption_policy
      # Delete: removing this resource also deletes the Kubernetes namespace and
      # everything in it, so a destroy leaves nothing behind.
      deletePolicy = var.delete_policy
    }
  }

  response_export_values = ["properties.provisioningState"]
}
