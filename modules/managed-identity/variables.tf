variable "name" {
  description = "Name of the user-assigned managed identity, e.g. id-aks-kubelet-dev-eus2."
  type        = string

  validation {
    # Azure rules for identities differ from network resources: 3-128 characters,
    # only letters, digits, '-' and '_' (no dots), starting with a letter or digit.
    condition     = can(regex("^[a-zA-Z0-9][a-zA-Z0-9_-]{2,127}$", var.name))
    error_message = "name must be 3-128 characters of letters, digits, '-' or '_' (no dots), starting with a letter or digit."
  }
}

variable "resource_group_name" {
  description = "Name of the existing resource group to create the identity in (the resource-group module's name output)."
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
    # Requiring the short form avoids Terraform seeing "East US 2" and "eastus2"
    # as different values and planning to replace the identity.
    condition     = can(regex("^[a-z0-9]+$", var.location))
    error_message = "location must be a short lowercase region name such as eastus2."
  }
}

variable "tags" {
  description = "Tags to apply to the identity, e.g. { environment = \"dev\" }."
  type        = map(string)
  default     = {}
}

variable "federated_credentials" {
  description = <<-EOT
    Outside identities allowed to sign in as this identity without a secret
    (OIDC), keyed by credential name. Example for GitHub Actions:
      {
        github-dev = {
          issuer  = "https://token.actions.githubusercontent.com"
          subject = "repo:my-org/my-repo:environment:dev"
        }
      }
    audiences defaults to Azure's standard value. Default {}: none.
  EOT
  type = map(object({
    issuer    = string
    subject   = string
    audiences = optional(list(string), ["api://AzureADTokenExchange"])
  }))
  default = {}

  validation {
    # Azure: 3-120 characters, letters, digits, '-' and '_', starting with a letter or digit.
    condition     = alltrue([for k in keys(var.federated_credentials) : can(regex("^[a-zA-Z0-9][a-zA-Z0-9_-]{2,119}$", k))])
    error_message = "Each federated credential name must be 3-120 characters of letters, digits, '-' or '_', starting with a letter or digit."
  }

  validation {
    # The issuer's signing keys are fetched over the network; only HTTPS is safe.
    condition     = alltrue([for c in values(var.federated_credentials) : startswith(c.issuer, "https://")])
    error_message = "Each issuer must be an https:// URL."
  }

  validation {
    # Azure matches the subject exactly. A '*' would NOT act as a wildcard, it
    # would just never match, so reject it to avoid a confusing silent failure.
    condition     = alltrue([for c in values(var.federated_credentials) : length(trimspace(c.subject)) > 0 && !strcontains(c.subject, "*")])
    error_message = "Each subject must be non-empty and exact (no '*' wildcards)."
  }

  validation {
    condition     = alltrue([for c in values(var.federated_credentials) : length(c.audiences) > 0])
    error_message = "Each federated credential needs at least one audience."
  }
}
