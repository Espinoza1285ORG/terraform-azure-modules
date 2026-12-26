variable "name" {
  description = "Name of the node pool, e.g. apppool."
  type        = string

  validation {
    # Azure rule for Linux node pools: 1-12 lowercase letters and digits,
    # starting with a letter.
    condition     = can(regex("^[a-z][a-z0-9]{0,11}$", var.name))
    error_message = "name must be 1-12 lowercase letters and digits, starting with a letter."
  }
}

variable "cluster_id" {
  description = "Azure resource ID of the AKS cluster (the aks module's id output)."
  type        = string

  validation {
    condition     = can(regex("(?i)^/subscriptions/[0-9a-f-]{36}/resourceGroups/[^/]+/providers/Microsoft\\.ContainerService/managedClusters/[^/]+$", var.cluster_id))
    error_message = "cluster_id must be an AKS cluster resource ID: /subscriptions/<id>/resourceGroups/<rg>/providers/Microsoft.ContainerService/managedClusters/<name>."
  }
}

variable "vnet_subnet_id" {
  description = "Full resource ID of the subnet for the node VMs. Use the cluster's own subnet."
  type        = string

  validation {
    # Case-sensitive on purpose: azurerm 4.x rejects "resourcegroups".
    condition     = can(regex("^/subscriptions/[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}/resourceGroups/[^/]+/providers/Microsoft\\.Network/virtualNetworks/[^/]+/subnets/[^/]+$", var.vnet_subnet_id))
    error_message = "vnet_subnet_id must be a full subnet resource ID with exact capitals: /subscriptions/<guid>/resourceGroups/<rg>/providers/Microsoft.Network/virtualNetworks/<vnet>/subnets/<subnet>."
  }
}

variable "vm_size" {
  description = "VM size of the nodes, e.g. Standard_D2pls_v7 (Arm64: images must be built for linux/arm64). This is the main cost of the pool."
  type        = string

  validation {
    condition     = can(regex("^Standard_[A-Za-z0-9_]+$", var.vm_size))
    error_message = "vm_size must be a full Azure VM size name such as Standard_D2pls_v7."
  }
}

variable "node_count" {
  description = "Fixed number of nodes (there is no autoscaler). 1 is cheapest but has no redundancy."
  type        = number
  default     = 1

  validation {
    condition     = var.node_count >= 1 && var.node_count <= 100 && floor(var.node_count) == var.node_count
    error_message = "node_count must be a whole number from 1 to 100."
  }
}

variable "os_disk_size_gb" {
  description = "OS disk size per node. 64 GB halves the cost of Azure's 128 GB default and is plenty for this project."
  type        = number
  default     = 64

  validation {
    condition     = var.os_disk_size_gb >= 30 && var.os_disk_size_gb <= 2048 && floor(var.os_disk_size_gb) == var.os_disk_size_gb
    error_message = "os_disk_size_gb must be a whole number from 30 to 2048."
  }
}

variable "zones" {
  description = "Optional availability zones for the nodes, e.g. [\"1\", \"2\", \"3\"]. No extra cost, but only useful with 2+ nodes."
  type        = list(string)
  default     = []

  validation {
    condition     = alltrue([for z in var.zones : contains(["1", "2", "3"], z)])
    error_message = "zones entries must be \"1\", \"2\" or \"3\"."
  }
}

variable "kubernetes_version" {
  description = "Kubernetes MINOR version, e.g. \"1.33\" (not \"1.33.4\"): AKS applies patches automatically. null = AKS's current default."
  type        = string
  default     = null

  validation {
    condition     = var.kubernetes_version == null || can(regex("^[0-9]+\\.[0-9]+$", var.kubernetes_version))
    error_message = "kubernetes_version must be a minor version such as 1.33 (no patch number), or null."
  }
}

variable "node_labels" {
  description = "Kubernetes labels on every node, e.g. { workload = \"observability\" }. Pods choose the pool with a matching nodeSelector."
  type        = map(string)
  default     = {}

  validation {
    condition = alltrue([
      for k, v in var.node_labels :
      can(regex("^([a-z0-9]([-a-z0-9.]*[a-z0-9])?/)?[A-Za-z0-9]([-A-Za-z0-9_.]{0,61}[A-Za-z0-9])?$", k))
      && can(regex("^([A-Za-z0-9]([-A-Za-z0-9_.]{0,61}[A-Za-z0-9])?)?$", v))
      && !startswith(k, "kubernetes.azure.com/")
    ])
    error_message = "node_labels keys and values must be valid Kubernetes labels (letters, digits, -, _ and ., at most 63 characters), and keys can't use AKS's own kubernetes.azure.com/ prefix."
  }
}

variable "node_taints" {
  description = "Kubernetes taints on every node, as \"key=value:Effect\", e.g. [\"workload=observability:NoSchedule\"]. Only pods that tolerate the taint can run there."
  type        = list(string)
  default     = []

  validation {
    condition     = alltrue([for t in var.node_taints : can(regex("^[A-Za-z0-9]([-A-Za-z0-9_./]{0,251}[A-Za-z0-9])?(=[A-Za-z0-9]([-A-Za-z0-9_.]{0,61}[A-Za-z0-9])?)?:(NoSchedule|PreferNoSchedule|NoExecute)$", t))])
    error_message = "Each node_taints entry must look like key=value:Effect (or key:Effect), where Effect is NoSchedule, PreferNoSchedule or NoExecute."
  }
}

variable "tags" {
  description = "Tags to apply to the node pool, e.g. { environment = \"dev\" }."
  type        = map(string)
  default     = {}
}
