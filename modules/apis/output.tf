output "enabled_apis" {
  value       = values(google_project_service.apis)[*].id
  description = "Pass this to service_dependencies on workload modules to enforce API enablement order."
}