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
    prefix = "terraform"
  }
}

resource "google_storage_bucket" "state" {
  name     = var.state_bucket
  location = var.region

  uniform_bucket_level_access = true
  public_access_prevention    = "enforced"

  versioning {
    enabled = true
  }

  force_destroy = false

  lifecycle {
    prevent_destroy = true
  }
}
