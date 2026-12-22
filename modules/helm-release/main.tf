# Installs one Helm chart into a Kubernetes cluster.
#
# Helm is a package manager for Kubernetes: a chart is a packaged app (its
# Deployments, Services and so on), and a release is one installed copy of it.
# The chart version is required, so an upgrade only happens when someone changes
# it on purpose.
resource "helm_release" "this" {
  name             = var.name
  namespace        = var.namespace
  create_namespace = var.create_namespace

  repository = var.repository
  chart      = var.chart
  version    = var.chart_version

  # Settings for the chart, as YAML. Later entries override earlier ones.
  values = var.values

  # If an install or upgrade fails, Helm undoes it, so the cluster isn't left
  # half changed.
  atomic          = var.atomic
  cleanup_on_fail = true
  wait            = var.wait
  timeout         = var.timeout

  # Keep a few old versions for "helm rollback", without growing forever.
  max_history = 5
}
