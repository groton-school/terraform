resource "google_project_service" "apis" {
  for_each = toset(flatten(var.required_apis))

  project            = var.project_id
  service            = each.key
  disable_on_destroy = var.disable_on_destroy
}