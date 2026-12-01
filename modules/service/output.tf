output "required_apis" {
  value = [
    "run.googleapis.com",
    "secretmanager.googleapis.com",
    "iam.googleapis.com",
  ]
}

output "uri" {
  value = google_cloud_run_v2_service.service.uri
}
