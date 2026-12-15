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
  services = {
    app    = "app"
    tokens = "tokens"
  }
  source_path = "${path.root}/../${var.source_path}"
}

data "google_project" "project" {
  project_id = var.project_id
}

module "apis" {
  source = "git::ssh://git@github.com/groton-school/terraform.git//modules/apis?ref=v2.1.1"

  project_id = var.project_id
  required_apis = [
    module.artifacts.required_apis,
    module.runners.required_apis,
    module.database.required_apis,
    module.tokens.required_apis,
    module.app.required_apis
  ]
}

module "artifacts" {
  source = "git::ssh://git@github.com/groton-school/terraform.git//modules/artifacts?ref=v2.1.1"

  project_id   = data.google_project.project.project_id
  region       = module.database.region
  source_path  = local.source_path
  services     = local.services
  enabled_apis = module.apis.enabled_apis
}

module "runners" {
  source = "git::ssh://git@github.com/groton-school/terraform.git//modules/runners?ref=v2.1.1"

  project_id   = data.google_project.project.project_id
  services     = keys(local.services)
  enabled_apis = module.apis.enabled_apis
}

module "database" {
  source = "git::ssh://git@github.com/groton-school/terraform.git//modules/database?ref=v2.1.1"

  project_id  = data.google_project.project.project_id
  region      = var.region
  database_id = var.database_id
  accessors = {
    app = module.runners.emails.app
  }
  ttl = {
    "sessions"     = "expires"
    "accessTokens" = "expiresAt"
    "idTokens"     = "exp"
  }
  enabled_apis = module.apis.enabled_apis
}

locals {
  service_uris = {
    app = coalesce(
      var.app_url,
      "https://${local.services.app}-${data.google_project.project.number}.${module.database.region}.run.app"
    )
    tokens = coalesce(
      var.tokens_url,
      "https://${local.services.tokens}-${data.google_project.project.number}.${module.database.region}.run.app"
    )
  }
}

module "tokens" {
  source = "git::ssh://git@github.com/groton-school/terraform.git//modules/service?ref=v2.1.1"

  project_id      = data.google_project.project.project_id
  region          = module.database.region
  name            = "tokens"
  image           = module.artifacts.uris.tokens
  service_account = module.runners.emails.tokens
  secrets_read_only = {
    "VC_SVC_CREDENTIALS" = <<-EOT
      {
        "school_route": "groton",
        "client_id": "",
        "client_secret": "",
        "redirect_uri": "${local.service_uris.app}/api/auth/delegate/redirect"
      }
    EOT
  }
  secrets_read_write = {
    "VC_SVC_TOKEN" = "Will be replaced when app is authorized"
  }
  env_vars = {
    "GOOGLE_CLOUD_PROJECT" = data.google_project.project.project_id
    "PUBLIC_URL"           = local.service_uris.tokens
    "DEBUG"                = var.debug
  }
  min_instance_count = 1
  max_instance_count = 1
  invokers           = { app = module.runners.emails.app }
  public             = false
  enabled_apis       = module.apis.enabled_apis
}

module "app" {
  source = "git::ssh://git@github.com/groton-school/terraform.git//modules/service?ref=v2.1.1"

  project_id         = data.google_project.project.project_id
  region             = module.database.region
  name               = local.services.app
  image              = module.artifacts.uris.app
  min_instance_count = 1
  service_account    = module.runners.emails.app
  secrets_read_only = {
    "AUTH_SECRET"           = "pnpx auth secret"
    "AUTH_VERACROSS_ID"     = "From Veracross OAuth App"
    "AUTH_VERACROSS_SECRET" = "From Veracross OAuth App"
    "AUTH_ENCRYPT_PASSWORD" = "Generate secure random password"
    "AUTH_ENCRYPT_SALT"     = "Generate secure random salt"
  }
  env_vars = {
    "DATABASE_ID"          = module.database.database_id
    "VC_SVC_CONSUMER_URL"  = local.service_uris.app
    "VC_SVC_PROVIDER_URL"  = module.tokens.uri
    "VC_SVC_ROUTE"         = "groton"
    "AUTH_TRUST_HOST"      = "true"
    "AUTH_URL"             = local.service_uris.app
    "AUTH_VERACROSS_ROUTE" = "groton"
    "DEBUG"                = var.debug
  }
  public       = true
  enabled_apis = module.apis.enabled_apis
}
