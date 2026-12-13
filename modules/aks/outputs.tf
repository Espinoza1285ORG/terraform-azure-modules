# No kube_config output: it contains credentials and would be stored in plain
# text in the state file. With local accounts disabled, kubectl access is via
# Entra ID instead: az aks get-credentials + kubelogin.

output "id" {
  description = "Resource ID of the cluster; use as the scope for Azure Kubernetes Service RBAC role assignments."
  value       = azurerm_kubernetes_cluster.this.id
}

output "name" {
  description = "Name of the cluster, e.g. for: az aks get-credentials --name <name>."
  value       = azurerm_kubernetes_cluster.this.name
}

output "oidc_issuer_url" {
  description = "OIDC issuer URL, needed to set up workload identity for pods."
  value       = azurerm_kubernetes_cluster.this.oidc_issuer_url
}

output "node_resource_group" {
  description = "Resource group Azure creates automatically for the node VMs, disks and load balancer (MC_...)."
  value       = azurerm_kubernetes_cluster.this.node_resource_group
}
