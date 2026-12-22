# The chart settings (values) are deliberately not output: they could contain
# secrets.

output "name" {
  description = "Name of the release."
  value       = helm_release.this.name
}

output "namespace" {
  description = "Namespace the release is installed in."
  value       = helm_release.this.namespace
}

output "chart_version" {
  description = "Chart version that is installed."
  value       = helm_release.this.version
}

output "status" {
  description = "Helm's status for the release, e.g. deployed."
  value       = helm_release.this.status
}
