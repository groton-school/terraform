terraform {
  required_providers {
    google = {
      source  = "hashicorp/google"
      version = "8.12"
    }
  }
}

provider "google" {
  project = var.project_id
  region  = var.region
}

terraform {
  backend "gcs" {
    bucket = "groton-terraform"
    prefix = null
  }
}

locals {
  source_path = "${path.root}/../"
}

data "google_project" "project" {
  project_id = var.project_id
}

module "apis" {
  source = "git::ssh://git@github.com/groton-school/terraform.git//modules/apis?ref=v2.1.0"

  project_id = var.project_id
  required_apis = [
    module.artifacts.required_apis,
    module.runners.required_apis,
    module.app.required_apis
  ]
}

module "artifacts" {
  source = "git::ssh://git@github.com/groton-school/terraform.git//modules/artifacts?ref=v2.1.0"

  project_id   = data.google_project.project.project_id
  region       = var.region
  source_path  = local.source_path
  services     = { app = "." }
  enabled_apis = module.apis.enabled_apis
}

locals {
  service_names = {
    app = "app"
  }
}

module "runners" {
  source = "git::ssh://git@github.com/groton-school/terraform.git//modules/runners?ref=v2.1.0"

  project_id   = data.google_project.project.project_id
  services     = [local.service_names.app]
  enabled_apis = module.apis.enabled_apis
}

locals {
  service_uris = {
    app = coalesce(
      var.app_url,
      "https://${local.service_names.app}-${data.google_project.project.number}.${var.region}.run.app"
    )
  }
}

module "app" {
  source = "git::ssh://git@github.com/groton-school/terraform.git//modules/service?ref=v2.1.0"

  project_id      = data.google_project.project.project_id
  region          = var.region
  name            = local.app
  image           = module.artifacts.uris.app
  service_account = module.runners.emails.app
  env_vars = {
    "DEBUG" = var.debug
  }
  public       = true
  enabled_apis = module.apis.enabled_apis
}
