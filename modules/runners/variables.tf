variable "project_id" {
  type = string
}

variable "services" {
  description = "Service names"
  type        = list(string)
}

variable "enabled_apis" {
  type    = list(string)
  default = []
}