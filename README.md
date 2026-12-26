# terraform-azure-modules

Reusable, versioned Terraform modules for Azure. This repository only holds the
blueprints: it creates nothing by itself.
[terraform-azure-live](https://github.com/Espinoza1285ORG/terraform-azure-live)
uses them to build the real dev and prod environments.

## Modules

| Module | Creates |
|---|---|
| `resource-group` | Resource group |
| `vnet`, `subnet` | Private network and its subnets |
| `nsg`, `nsg-rule` | Firewall (network security group) and one rule |
| `route-table`, `route` | Route table and one route |
| `subnet-nsg-association`, `subnet-route-table-association` | Attach a firewall or a route table to a subnet |
| `managed-identity` | Identity without a password, optionally trusted by GitHub Actions (OIDC) |
| `role-assignment` | One Azure role for one identity on one scope |
| `acr` | Container registry |
| `aks` | Kubernetes cluster with its system node pool |
| `aks-node-pool` | Extra node pool for apps. Regular machines only, no Spot. Optional labels and taints to choose which pods run there |
| `aks-managed-namespace` | Kubernetes namespace managed by Azure, with a CPU and memory quota |
| `storage-account` | Storage account |
| `helm-release` | One Helm chart installed in a Kubernetes cluster, with an exact chart version. Uses the `helm` provider instead of `azurerm` |

## Structure

```
modules/<name>/
  main.tf        the resource
  variables.tf   inputs, with validation rules
  outputs.tf     values other modules need, such as the ID
  versions.tf    Terraform and provider versions
  tests/         tests that run without Azure
.github/workflows/ci.yml   checks for every pull request
.github/dependabot.yml     update proposals
```

Each module does one small job, so it can be tested and changed on its own.

## Technologies

Terraform (CI uses 1.17.3), the `azurerm`, `azapi` and `helm` providers, `terraform test`,
TFLint, Trivy and GitHub Actions.

## Prerequisites and authentication

To work on a module you need Git and Terraform 1.9 or newer. TFLint and Trivy are
optional, because CI runs them too. **No Azure login is needed**: the tests use a
mock provider. Azure sign-in happens only in terraform-azure-live.

## Using a module

Pin a release with `?ref=`, never `main`, so a change here can't alter an
environment by surprise:

```hcl
module "resource_group" {
  source   = "git::https://github.com/Espinoza1285ORG/terraform-azure-modules.git//modules/resource-group?ref=v0.2.1"
  name     = "rg-example-dev-eus2"
  location = "eastus2"
}
```

The inputs and their rules are in each module's `variables.tf`.

## Checking a change

```bash
terraform fmt -check -recursive
cd modules/resource-group
terraform init -backend=false
terraform validate
terraform test
```

`ci.yml` runs the same checks on every pull request and every push to `main`,
for every module, plus TFLint and a Trivy security scan that fails on HIGH or
CRITICAL findings. It can also be started by hand: Actions > CI > Run workflow.

## Releasing and deploying

1. Merge the pull request and wait for CI on `main` to pass.
2. Tag the merge commit and publish a release:

   ```bash
   git tag -a v0.2.2 -m "v0.2.2"
   git push origin v0.2.2
   gh release create v0.2.2 --verify-tag --generate-notes
   ```

3. In terraform-azure-live, change `modules_version` in `common.hcl` through a
   pull request, then run **Terragrunt plan** and **Terragrunt apply**.

A release alone changes nothing in Azure. Existing tags are never moved.

## Troubleshooting

| Problem | Cause | Fix |
|---|---|---|
| Azure rejects the managed namespace with `LocationRequired`, although plan passed | Azure's API needs a location, and plan doesn't check it | Fixed in v0.2.1: `location` is a required input |
| Azure rejects the namespace's CPU limit | It only accepts millicores | Write `1000m`, not `1`. The module doesn't check this yet |
| `terraform test` passes, but apply fails | Tests use a mock provider, so they can't see Azure's own rules, quotas or VM availability | Read the error in the apply log. Try the change in dev first |
| A fix here has no effect in an environment | The environment is pinned to an older release | Release it, then update `modules_version` |

## Destroying safely

There is nothing to destroy here. Azure resources are removed with the
**Terragrunt destroy** workflow in
[terraform-azure-live](https://github.com/Espinoza1285ORG/terraform-azure-live#destroying-safely).
Don't delete release tags: environments pinned to them could no longer be
planned, applied or destroyed.
