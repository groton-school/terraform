output "dependency_ids" {
  value       = values(google_project_service.apis)[*].id
  description = "Pass this to service_dependencies on workload modules to enforce API enablement order."
}

output "enabled_apis" {
  value       = sort(keys(google_project_service.apis))
  description = "Deduplicated list of enabled APIs."
}
