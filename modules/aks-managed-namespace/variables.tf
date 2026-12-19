variable "name" {
  description = "Kubernetes namespace name, e.g. python-demo-app."
  type        = string

  validation {
    # Kubernetes namespace rules (DNS label): 1-63 lowercase letters, digits and
    # '-', starting and ending with a letter or digit.
    condition     = can(regex("^[a-z0-9]([a-z0-9-]{0,61}[a-z0-9])?$", var.name))
    error_message = "name must be 1-63 lowercase letters, digits or '-', starting and ending with a letter or digit."
  }

  validation {
    # These belong to Kubernetes and AKS itself.
    condition     = !contains(["default", "kube-system", "kube-public", "kube-node-lease", "gatekeeper-system"], var.name)
    error_message = "name must not be a namespace reserved by Kubernetes or AKS."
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

variable "location" {
  description = "Azure region of the cluster in its short lowercase form, e.g. eastus2. Azure requires it, and it must match the cluster's region."
  type        = string

  validation {
    condition     = can(regex("^[a-z0-9]+$", var.location))
    error_message = "location must be a short lowercase region name such as eastus2."
  }
}

variable "labels" {
  description = "Kubernetes labels for the namespace, e.g. Pod Security Standards: { \"pod-security.kubernetes.io/enforce\" = \"restricted\" }."
  type        = map(string)
  default     = {}
}

variable "annotations" {
  description = "Kubernetes annotations for the namespace."
  type        = map(string)
  default     = {}
}

variable "resource_quota" {
  description = "Total CPU and memory all pods in the namespace may request and use, in Kubernetes units (CPU: \"500m\" = half a core; memory: \"512Mi\")."
  type = object({
    cpu_request    = optional(string, "500m")
    cpu_limit      = optional(string, "1")
    memory_request = optional(string, "512Mi")
    memory_limit   = optional(string, "1Gi")
  })
  default = {}

  validation {
    condition = alltrue([
      can(regex("^[0-9]+(\\.[0-9]+)?m?$", var.resource_quota.cpu_request)),
      can(regex("^[0-9]+(\\.[0-9]+)?m?$", var.resource_quota.cpu_limit)),
    ])
    error_message = "CPU values must be cores (\"1\", \"0.5\") or millicores (\"500m\")."
  }

  validation {
    condition = alltrue([
      can(regex("^[0-9]+(Ki|Mi|Gi|Ti)$", var.resource_quota.memory_request)),
      can(regex("^[0-9]+(Ki|Mi|Gi|Ti)$", var.resource_quota.memory_limit)),
    ])
    error_message = "Memory values must be a whole number with Ki, Mi, Gi or Ti, e.g. \"512Mi\"."
  }
}

variable "ingress_policy" {
  description = "Incoming traffic allowed into the namespace's pods: AllowAll, AllowSameNamespace or DenyAll. Use AllowAll for apps reached through a LoadBalancer service."
  type        = string
  default     = "AllowAll"

  validation {
    condition     = contains(["AllowAll", "AllowSameNamespace", "DenyAll"], var.ingress_policy)
    error_message = "ingress_policy must be AllowAll, AllowSameNamespace or DenyAll."
  }
}

variable "egress_policy" {
  description = "Outgoing traffic allowed from the namespace's pods: AllowAll, AllowSameNamespace or DenyAll."
  type        = string
  default     = "AllowAll"

  validation {
    condition     = contains(["AllowAll", "AllowSameNamespace", "DenyAll"], var.egress_policy)
    error_message = "egress_policy must be AllowAll, AllowSameNamespace or DenyAll."
  }
}

variable "adoption_policy" {
  description = "What to do if a namespace with this name already exists in the cluster: Never (fail), IfIdentical or Always (take it over)."
  type        = string
  default     = "Never"

  validation {
    condition     = contains(["Never", "IfIdentical", "Always"], var.adoption_policy)
    error_message = "adoption_policy must be Never, IfIdentical or Always."
  }
}

variable "delete_policy" {
  description = "What happens to the Kubernetes namespace when this resource is deleted: Delete (remove it and its contents) or Keep."
  type        = string
  default     = "Delete"

  validation {
    condition     = contains(["Delete", "Keep"], var.delete_policy)
    error_message = "delete_policy must be Delete or Keep."
  }
}

variable "tags" {
  description = "Azure tags for the managed namespace resource."
  type        = map(string)
  default     = {}
}
