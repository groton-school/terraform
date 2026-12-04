resource "google_secret_manager_secret" "secrets_read_only" {
  for_each = var.secrets_read_only

  secret_id = each.key
  replication {
    auto {}
  }

  depends_on = [var.enabled_apis]
}

resource "google_secret_manager_secret" "secrets_read_write" {
  for_each = var.secrets_read_write

  project   = var.project_id
  secret_id = each.key
  replication {
    auto {}
  }

  depends_on = [var.enabled_apis]
}

resource "google_secret_manager_secret_version" "init" {
  for_each = merge(
    google_secret_manager_secret.secrets_read_only,
    google_secret_manager_secret.secrets_read_write
  )

  project = var.project_id
  secret  = each.value.id
  secret_data = try(
    var.secrets_read_only[each.value.secret_id],
    var.secrets_read_write[each.value.secret_id]
  )

  lifecycle {
    ignore_changes = [secret_data, enabled]
  }
}

resource "google_secret_manager_secret_iam_member" "secret_read_access" {
  for_each = merge(
    google_secret_manager_secret.secrets_read_only,
    google_secret_manager_secret.secrets_read_write
  )

  project   = var.project_id
  secret_id = each.value.secret_id
  role      = "roles/secretmanager.secretAccessor"
  member    = "serviceAccount:${var.service_account}"
}

resource "google_secret_manager_secret_iam_member" "secret_write_access" {
  for_each = google_secret_manager_secret.secrets_read_write

  project   = var.project_id
  secret_id = each.key
  role      = "roles/secretmanager.secretVersionManager"
  member    = "serviceAccount:${var.service_account}"
}


resource "google_cloud_run_v2_service" "this" {
  name                = var.name
  location            = var.region
  deletion_protection = false

  project = var.project_id

  dynamic "scaling" {
    for_each = var.min_instance_count != null ? [var.min_instance_count] : []

    content {
      min_instance_count = scaling.value
    }
  }

  template {
    service_account = var.service_account

    dynamic "scaling" {
      for_each = var.max_instance_count != null ? [var.max_instance_count] : []

      content {
        max_instance_count = scaling.value
      }
    }

    containers {
      image = var.image
      ports {
        container_port = 8080
      }

      dynamic "env" {
        for_each = var.env_vars

        content {
          name  = env.key
          value = env.value
        }
      }

      dynamic "env" {
        for_each = google_secret_manager_secret.secrets_read_only

        content {
          name = env.key
          value_source {
            secret_key_ref {
              secret  = env.value.secret_id
              version = "latest"
            }
          }
        }
      }
    }
  }

  depends_on = [
    var.enabled_apis,
    google_secret_manager_secret_version.init,
    google_secret_manager_secret_iam_member.secret_read_access
  ]
}

resource "google_cloud_run_v2_service_iam_member" "public" {
  count = var.public ? 1 : 0

  project  = var.project_id
  location = google_cloud_run_v2_service.this.location
  name     = google_cloud_run_v2_service.this.name
  role     = "roles/run.invoker"
  member   = "allUsers"
}

resource "google_cloud_run_v2_service_iam_member" "invokers" {
  for_each = var.invokers

  project  = var.project_id
  location = google_cloud_run_v2_service.this.location
  name     = google_cloud_run_v2_service.this.name
  role     = "roles/run.invoker"
  member   = "serviceAccount:${each.value}"
}

locals {
  has_domain = var.domain_name != null && var.domain_name != ""
}

resource "google_dns_managed_zone" "this" {
  count = local.has_domain ? 1 : 0

  project     = var.project_id
  name        = "${replace(var.domain_name, ".", "-")}-zone"
  dns_name    = "${var.domain_name}." # Trailing dot required
  description = "Managed zone for ${var.domain_name}"
}

resource "google_cloud_run_domain_mapping" "this" {
  count = local.has_domain ? 1 : 0

  project  = var.project_id
  location = var.region
  name     = var.domain_name

  metadata {
    namespace = var.project_id
  }

  spec {
    route_name = google_cloud_run_v2_service.this.name
  }
}
