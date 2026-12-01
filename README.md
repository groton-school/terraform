# @groton/terraform

Common Terraform modules and scripts

## Requires

The macOS-flavored set of requirements (your mileage may vary):

```sh
brew install terraform
brew install gcloud-cli
```

## Install

```sh
pnpm install -D @groton/terraform
pnpm setup-terraform
```

## Use

This repo provides a number of re-usable Terraform modules in the [`modules`](./modules/) directory. By convention, these can be added to a Terraform declaration by URL:

```hcl
module "apis" {
  source = "git::ssh://git@github.com/groton-school/terraform.git//modules/apis?ref=v2.0.1"
  project_id = var.project_id
  required_apis = [
    module.database.required_apis,
  ]
}

module "database" {
  source = "git::ssh://git@github.com/groton-school/terraform.git//modules/database?ref=v2.0.1"
  project_id = var.project_id
  database_id = var.database_id
  required_apis = module.apis.dependency_ids
}
```

In addition there are some convenience scripts that the `setup-terraform` script references when configuring package scripts:

| Script                | Use                                                                                                                                                                                                                        |
| --------------------- | -------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------- |
| `setup-terraform`     | Sets up the local project deploy to Google Cloud using a Terraform `infra` directory and `turbo` monorepo pruning. Invoke with `--help` or `-h` for all options.                                                           |
| `swap-gitignore`      | Swaps between a [default `.gitignore`](./bin/gitignore/commit.gitignore) value for managing a GitHub repository and a [`.gitignore` that is tailored more specifically to `turbo prune`](./bin/gitignore/prune.gitignore). |
| `require-gcloud-auth` | `gcloud` is required for Terraform artifact management using [`modules/artifacts`](./modules/artifacts/). This script ensures that `gcloud` is authorized.                                                                 |
| `op-terraform`        | Requires the 1Password CLI tool `op`. Wraps `terraform init` and `terraform apply` with some useful flags and loads environment variables from the local `.env` file and 1Password.                                        |

## Templates

### `default`

A basic Google Cloud Run service with a runner service account, deployed from the local monorepo in a project in `/app`.

### `veracross-delegate`

A [Next.js](https://nextjs.org/) app in `/app` with Veracross SSO using [Auth.js](https://authjs.dev/) and a delegated Veracross service account user whose credentials and refresh token are stored in Google Cloud Secret Manager and managed by a service in `/services/tokens` using [@delegated-token/veracross](https://www.npmjs.com/package/@delegated-token/veracross)
