terraform {
  required_version = ">= 1.9"

  required_providers {
    helm = {
      source = "hashicorp/helm"
      # Any 3.x release, never 4.0. The exact version is locked by the caller
      # (Terragrunt + .terraform.lock.hcl).
      version = "~> 3.0"
    }
  }

  # No provider "helm" {} block here on purpose: the caller says which cluster
  # to install into and how to sign in, which keeps this module neutral.
}
