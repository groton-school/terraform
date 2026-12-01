variable "project_id" {
  type        = string
  description = "GCP project ID where APIs will be enabled."
}

variable "required_apis" {
  type        = list(list(string))
  description = "Lists of required_apis outputs from active workload modules."
}

variable "disable_on_destroy" {
  type        = bool
  default     = false
  description = "Whether to disable services when the Terraform resource is destroyed."
}