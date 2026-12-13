# Inputs for the AKS module, grouped as in the design:
#   1. Basics      2. Networking      3. Identities
#   4. Security    5. Node pool/cost  6. Upgrades
#
# Regex reminders:
#   [0-9a-f]{8}-...-[0-9a-f]{12}   a GUID (8-4-4-4-12 lowercase hex characters)
#   [^/]+      one or more characters that are not "/" (a single name)
#   \\.        a literal dot

# ---------------------------------------------------------------------------
# 1. Basics
# ---------------------------------------------------------------------------

variable "name" {
  description = "Cluster name, e.g. aks-app-dev-eus2. Also used as the DNS prefix of the API server address."
  type        = string

  validation {
    # The name doubles as the DNS prefix, so it follows the stricter DNS rules:
    # 2-54 characters, lowercase letters, digits and '-', not starting or
    # ending with '-'.
    condition     = can(regex("^[a-z0-9][a-z0-9-]{0,52}[a-z0-9]$", var.name))
    error_message = "name must be 2-54 characters of lowercase letters, digits and '-', starting and ending with a letter or digit."
  }
}

variable "resource_group_name" {
  description = "Name of the existing resource group to create the cluster in (the resource-group module's name output)."
  type        = string

  validation {
    condition     = length(trimspace(var.resource_group_name)) > 0
    error_message = "resource_group_name must not be empty."
  }
}

variable "location" {
  description = "Azure region in its short lowercase form, e.g. eastus2 (not \"East US 2\")."
  type        = string

  validation {
    condition     = can(regex("^[a-z0-9]+$", var.location))
    error_message = "location must be a short lowercase region name such as eastus2."
  }
}

variable "sku_tier" {
  description = "Control plane tier. Free = no cost, no uptime SLA (dev). Standard = ~$73/month with a 99.9%+ SLA (production)."
  type        = string
  default     = "Free"

  validation {
    condition     = contains(["Free", "Standard"], var.sku_tier)
    error_message = "sku_tier must be Free or Standard."
  }
}

variable "tags" {
  description = "Tags to apply to the cluster, e.g. { environment = \"dev\" }."
  type        = map(string)
  default     = {}
}

# ---------------------------------------------------------------------------
# 2. Networking (Azure CNI Overlay + Cilium)
#
# Three address ranges must never overlap: the VNet (nodes), pod_cidr and
# service_cidr. This module checks pod_cidr vs service_cidr; it cannot see the
# VNet's range, so the caller (Terragrunt) must keep the VNet outside both.
# ---------------------------------------------------------------------------

variable "vnet_subnet_id" {
  description = "Full resource ID of the subnet for the node VMs (the subnet module's id output). With overlay, only nodes use subnet IPs."
  type        = string

  validation {
    # Case-sensitive on purpose: azurerm 4.x rejects "resourcegroups".
    condition     = can(regex("^/subscriptions/[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}/resourceGroups/[^/]+/providers/Microsoft\\.Network/virtualNetworks/[^/]+/subnets/[^/]+$", var.vnet_subnet_id))
    error_message = "vnet_subnet_id must be a full subnet resource ID with exact capitals: /subscriptions/<guid>/resourceGroups/<rg>/providers/Microsoft.Network/virtualNetworks/<vnet>/subnets/<subnet>."
  }
}

variable "pod_cidr" {
  description = "Private range for pod IPs (the overlay). Must not overlap the VNet or service_cidr."
  type        = string
  default     = "192.168.0.0/16"

  validation {
    condition     = can(regex("^([0-9]{1,3}\\.){3}[0-9]{1,3}/[0-9]{1,2}$", var.pod_cidr)) && can(cidrhost(var.pod_cidr, 0))
    error_message = "pod_cidr must be an IPv4 CIDR range such as 192.168.0.0/16."
  }
}

variable "service_cidr" {
  description = "Private range for Kubernetes service IPs (internal only). Must not overlap the VNet or pod_cidr."
  type        = string
  default     = "172.16.0.0/16"

  validation {
    condition     = can(regex("^([0-9]{1,3}\\.){3}[0-9]{1,3}/[0-9]{1,2}$", var.service_cidr)) && can(cidrhost(var.service_cidr, 0))
    error_message = "service_cidr must be an IPv4 CIDR range such as 172.16.0.0/16."
  }

  validation {
    # Two CIDR blocks overlap exactly when their network addresses are equal
    # after both are cut down to the SHORTER of the two prefixes. Example:
    # 192.168.0.0/16 and 192.168.128.0/17 -> both cut to /16 -> 192.168.0.0
    # equals 192.168.0.0 -> overlap. try(..., true) lets the format rules above
    # report badly formatted ranges instead of this rule crashing on them.
    condition = try(
      cidrhost(format("%s/%d", cidrhost(var.service_cidr, 0), min(tonumber(split("/", var.service_cidr)[1]), tonumber(split("/", var.pod_cidr)[1]))), 0)
      !=
      cidrhost(format("%s/%d", cidrhost(var.pod_cidr, 0), min(tonumber(split("/", var.service_cidr)[1]), tonumber(split("/", var.pod_cidr)[1]))), 0),
      true
    )
    error_message = "service_cidr must not overlap pod_cidr."
  }
}

variable "dns_service_ip" {
  description = "IP of the cluster's internal DNS service. Must be inside service_cidr; .10 by convention."
  type        = string
  default     = "172.16.0.10"

  validation {
    condition     = can(regex("^([0-9]{1,3}\\.){3}[0-9]{1,3}$", var.dns_service_ip)) && can(cidrhost("${var.dns_service_ip}/32", 0))
    error_message = "dns_service_ip must be an IPv4 address such as 172.16.0.10."
  }

  validation {
    # Inside service_cidr: cutting dns_service_ip down to service_cidr's prefix
    # must give service_cidr's network address. The network address (.0) and
    # the first address (.1, used by the Kubernetes API service) are reserved.
    condition = try(
      cidrhost(format("%s/%s", var.dns_service_ip, split("/", var.service_cidr)[1]), 0) == cidrhost(var.service_cidr, 0) &&
      var.dns_service_ip != cidrhost(var.service_cidr, 0) &&
      var.dns_service_ip != cidrhost(var.service_cidr, 1),
      true
    )
    error_message = "dns_service_ip must be inside service_cidr and must not be its first two addresses (e.g. .0 or .1); use .10."
  }
}

# ---------------------------------------------------------------------------
# 3. Identities (created by the managed-identity module; their role
#    assignments are made separately with the role-assignment module)
# ---------------------------------------------------------------------------

variable "control_plane_identity_id" {
  description = "Resource ID of the control plane's user-assigned identity (managed-identity module's id output). Needs Network Contributor on the subnet and Managed Identity Operator on the kubelet identity."
  type        = string

  validation {
    condition     = can(regex("^/subscriptions/[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}/resourceGroups/[^/]+/providers/Microsoft\\.ManagedIdentity/userAssignedIdentities/[^/]+$", var.control_plane_identity_id))
    error_message = "control_plane_identity_id must be a full user-assigned identity resource ID: /subscriptions/<guid>/resourceGroups/<rg>/providers/Microsoft.ManagedIdentity/userAssignedIdentities/<name>."
  }
}

variable "kubelet_identity_id" {
  description = "Resource ID of the kubelet (node) user-assigned identity (managed-identity module's id output). Needs AcrPull on the registry."
  type        = string

  validation {
    condition     = can(regex("^/subscriptions/[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}/resourceGroups/[^/]+/providers/Microsoft\\.ManagedIdentity/userAssignedIdentities/[^/]+$", var.kubelet_identity_id))
    error_message = "kubelet_identity_id must be a full user-assigned identity resource ID: /subscriptions/<guid>/resourceGroups/<rg>/providers/Microsoft.ManagedIdentity/userAssignedIdentities/<name>."
  }

  validation {
    # Least privilege: the nodes run application code, so their identity must
    # not be the one that can change the network.
    condition     = lower(var.kubelet_identity_id) != lower(var.control_plane_identity_id)
    error_message = "kubelet_identity_id must be a different identity from control_plane_identity_id."
  }
}

variable "kubelet_identity_client_id" {
  description = "Client ID of the kubelet identity (managed-identity module's client_id output)."
  type        = string

  validation {
    condition     = can(regex("^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$", var.kubelet_identity_client_id))
    error_message = "kubelet_identity_client_id must be a lowercase GUID (the identity's client_id output)."
  }
}

variable "kubelet_identity_object_id" {
  description = "Object ID of the kubelet identity. The managed-identity module calls this same value principal_id."
  type        = string

  validation {
    condition     = can(regex("^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$", var.kubelet_identity_object_id))
    error_message = "kubelet_identity_object_id must be a lowercase GUID (the identity's principal_id output)."
  }
}

# ---------------------------------------------------------------------------
# 4. Security
# ---------------------------------------------------------------------------

variable "api_server_authorized_ip_ranges" {
  description = "Optional allow-list of public IPv4 addresses/CIDRs that may reach the API server. Empty = reachable from anywhere (Entra ID login still required). Note: GitHub-hosted runners would be blocked by a narrow list."
  type        = list(string)
  default     = []

  validation {
    condition = alltrue([
      for ip in var.api_server_authorized_ip_ranges :
      can(regex("^([0-9]{1,3}\\.){3}[0-9]{1,3}(/([0-9]|[12][0-9]|3[0-2]))?$", ip)) &&
      can(cidrhost(strcontains(ip, "/") ? ip : "${ip}/32", 0))
    ])
    error_message = "api_server_authorized_ip_ranges entries must be IPv4 addresses (203.0.113.10) or CIDR ranges (198.51.100.0/24)."
  }
}

# ---------------------------------------------------------------------------
# 5. Node pool and cost
# ---------------------------------------------------------------------------

variable "node_pool_name" {
  description = "Name of the (single) node pool, which runs both system components and apps."
  type        = string
  default     = "system"

  validation {
    # Azure rule for Linux node pools: 1-12 lowercase letters and digits,
    # starting with a letter.
    condition     = can(regex("^[a-z][a-z0-9]{0,11}$", var.node_pool_name))
    error_message = "node_pool_name must be 1-12 lowercase letters and digits, starting with a letter."
  }
}

variable "node_vm_size" {
  description = "VM size of the nodes. Standard_B2s (2 vCPU, 4 GB, ~$30/month) is the cheapest size AKS allows for system nodes; burstable, so not ideal for production."
  type        = string
  default     = "Standard_B2s"

  validation {
    condition     = can(regex("^Standard_[A-Za-z0-9_]+$", var.node_vm_size))
    error_message = "node_vm_size must be a full Azure VM size name such as Standard_B2s."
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

variable "node_min_count" {
  description = "Fewest nodes the autoscaler keeps. 1 is cheapest but has no redundancy."
  type        = number
  default     = 1

  validation {
    condition     = var.node_min_count >= 1 && var.node_min_count <= 100 && floor(var.node_min_count) == var.node_min_count
    error_message = "node_min_count must be a whole number from 1 to 100."
  }
}

variable "node_max_count" {
  description = "Most nodes the autoscaler may add. This caps the cost."
  type        = number
  default     = 2

  validation {
    condition     = var.node_max_count >= 1 && var.node_max_count <= 100 && floor(var.node_max_count) == var.node_max_count
    error_message = "node_max_count must be a whole number from 1 to 100."
  }

  validation {
    condition     = var.node_max_count >= var.node_min_count
    error_message = "node_max_count must be greater than or equal to node_min_count."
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

# ---------------------------------------------------------------------------
# 6. Upgrades
# ---------------------------------------------------------------------------

variable "kubernetes_version" {
  description = "Kubernetes MINOR version, e.g. \"1.33\" (not \"1.33.4\"): AKS applies patches automatically. null = AKS's current default."
  type        = string
  default     = null

  validation {
    condition     = var.kubernetes_version == null || can(regex("^[0-9]+\\.[0-9]+$", var.kubernetes_version))
    error_message = "kubernetes_version must be a minor version such as 1.33 (no patch number), or null."
  }
}

variable "maintenance_day" {
  description = "Day of the week when automatic upgrades may run."
  type        = string
  default     = "Sunday"

  validation {
    condition     = contains(["Monday", "Tuesday", "Wednesday", "Thursday", "Friday", "Saturday", "Sunday"], var.maintenance_day)
    error_message = "maintenance_day must be a day name such as Sunday."
  }
}

variable "maintenance_start_time" {
  description = "Start of the 4-hour maintenance window, 24-hour HH:MM."
  type        = string
  default     = "03:00"

  validation {
    condition     = can(regex("^([01][0-9]|2[0-3]):[0-5][0-9]$", var.maintenance_start_time))
    error_message = "maintenance_start_time must be 24-hour HH:MM, e.g. 03:00."
  }
}

variable "maintenance_utc_offset" {
  description = "Time zone of the maintenance window as a UTC offset, e.g. -08:00 for Pacific Standard Time."
  type        = string
  default     = "-08:00"

  validation {
    condition     = can(regex("^[+-](0[0-9]|1[0-4]):[0-5][0-9]$", var.maintenance_utc_offset))
    error_message = "maintenance_utc_offset must look like -08:00 or +05:30."
  }
}
