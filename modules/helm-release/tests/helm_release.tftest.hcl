# Tests for the helm-release module. Run from modules/helm-release with:
# terraform test. The mock provider never contacts a cluster and costs nothing.
mock_provider "helm" {}

variables {
  name          = "argocd"
  namespace     = "argocd"
  repository    = "https://argoproj.github.io/argo-helm"
  chart         = "argo-cd"
  chart_version = "9.4.1"
}

run "defaults_are_safe" {
  command = plan

  assert {
    condition     = helm_release.this.atomic == true && helm_release.this.cleanup_on_fail == true && helm_release.this.wait == true
    error_message = "A failed install must be undone, and the release must wait for its pods."
  }

  assert {
    condition     = helm_release.this.create_namespace == true && helm_release.this.timeout == 600 && helm_release.this.max_history == 5
    error_message = "Default namespace creation, timeout or history is wrong."
  }
}

run "inputs_are_passed_through" {
  command = plan

  variables {
    create_namespace = false
    values           = ["server:\n  replicas: 1\n"]
    atomic           = false
    wait             = false
    timeout          = 300
  }

  assert {
    condition     = helm_release.this.name == "argocd" && helm_release.this.namespace == "argocd" && helm_release.this.create_namespace == false
    error_message = "Name or namespace was not passed through."
  }

  assert {
    condition     = helm_release.this.repository == var.repository && helm_release.this.chart == "argo-cd" && helm_release.this.version == "9.4.1"
    error_message = "Chart source or version was not passed through."
  }

  assert {
    condition     = length(helm_release.this.values) == 1 && helm_release.this.values[0] == "server:\n  replicas: 1\n"
    error_message = "Values were not passed through."
  }

  assert {
    condition     = helm_release.this.atomic == false && helm_release.this.wait == false && helm_release.this.timeout == 300
    error_message = "Install settings were not passed through."
  }
}

run "rejects_unpinned_chart_versions" {
  command = plan

  variables {
    chart_version = "latest"
  }

  expect_failures = [var.chart_version]
}

run "rejects_version_ranges" {
  command = plan

  variables {
    chart_version = "^9.4"
  }

  expect_failures = [var.chart_version]
}

run "rejects_non_https_repositories" {
  command = plan

  variables {
    repository = "http://example.com/charts"
  }

  expect_failures = [var.repository]
}

run "rejects_invalid_names" {
  command = plan

  variables {
    name = "Argo_CD"
  }

  expect_failures = [var.name]
}

run "rejects_too_short_timeouts" {
  command = plan

  variables {
    timeout = 10
  }

  expect_failures = [var.timeout]
}
