output "required_apis" {
  value = [
    "run.googleapis.com",
    "secretmanager.googleapis.com",
    "iam.googleapis.com"
  ]
}

output "uri" {
  value = var.domain_name == null || var.domain_name == "" ? google_cloud_run_v2_service.this.uri : "https://${google_cloud_run_domain_mapping.this[0].name}"
}
