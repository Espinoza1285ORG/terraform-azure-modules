variable "name" {
  description = "Name of the release, e.g. argocd."
  type        = string

  validation {
    # Helm's rule: lowercase letters, digits and '-', at most 53 characters.
    condition     = can(regex("^[a-z0-9]([a-z0-9-]{0,51}[a-z0-9])?$", var.name))
    error_message = "name must be 1-53 lowercase letters, digits or '-', starting and ending with a letter or digit."
  }
}

variable "namespace" {
  description = "Kubernetes namespace to install into, e.g. argocd."
  type        = string

  validation {
    condition     = can(regex("^[a-z0-9]([a-z0-9-]{0,61}[a-z0-9])?$", var.namespace))
    error_message = "namespace must be a valid Kubernetes name: lowercase letters, digits or '-', at most 63 characters."
  }
}

variable "create_namespace" {
  description = "Create the namespace if it doesn't exist."
  type        = bool
  default     = true
}

variable "repository" {
  description = "URL of the chart repository, e.g. https://argoproj.github.io/argo-helm."
  type        = string

  validation {
    condition     = can(regex("^(https|oci)://", var.repository))
    error_message = "repository must start with https:// or oci://."
  }
}

variable "chart" {
  description = "Name of the chart in the repository, e.g. argo-cd."
  type        = string

  validation {
    condition     = can(regex("^[a-z0-9][a-z0-9._-]*$", var.chart))
    error_message = "chart must be a chart name such as argo-cd, not a path or URL."
  }
}

variable "chart_version" {
  description = "Exact chart version, e.g. 9.4.1. Required, so upgrades only happen on purpose."
  type        = string

  validation {
    # An exact version: no ranges such as ^9.0 or ~9.4, and never "latest".
    condition     = can(regex("^v?[0-9]+\\.[0-9]+\\.[0-9]+(-[0-9A-Za-z.-]+)?$", var.chart_version))
    error_message = "chart_version must be an exact version such as 9.4.1, not a range or latest."
  }
}

variable "values" {
  description = "Chart settings as YAML strings, e.g. [yamlencode({ replicas = 1 })]. Later entries override earlier ones. Never output."
  type        = list(string)
  default     = []
}

variable "atomic" {
  description = "Undo a failed install or upgrade automatically."
  type        = bool
  default     = true
}

variable "wait" {
  description = "Wait until the chart's pods are ready before finishing."
  type        = bool
  default     = true
}

variable "timeout" {
  description = "Seconds to wait for the install or upgrade."
  type        = number
  default     = 600

  validation {
    condition     = var.timeout >= 60 && var.timeout <= 3600 && floor(var.timeout) == var.timeout
    error_message = "timeout must be a whole number of seconds from 60 to 3600."
  }
}
