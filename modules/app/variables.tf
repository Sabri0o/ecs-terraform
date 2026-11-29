variable "name" {
  type        = string
  description = "Name prefix for every resource in this module, e.g. ecs-terraform-dev-app"
}

variable "log_retention_days" {
  type        = number
  description = "How long CloudWatch keeps the container logs"
  default     = 7
}